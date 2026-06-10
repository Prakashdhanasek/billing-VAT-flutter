import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/order_type_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/table_status_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/running_kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/select_item_screen.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class KotScreen extends StatefulWidget {
  const KotScreen({super.key});

  @override
  State<KotScreen> createState() => _KotScreenState();
}

class _KotScreenState extends State<KotScreen> {
  final ValueNotifier<String> selectedTableNotifier = ValueNotifier('');
  int? _selectedBranchId;
  int _tableCount = 0;
  bool _isMergeMode = false;
  final Set<String> _mergeTables = {};
  String? _primaryMergeTable;
  final TextEditingController _tableSearchController = TextEditingController();
  final FocusNode _tableSearchFocusNode = FocusNode();
  String _tableSearchQuery = '';

  @override
  void dispose() {
    _tableSearchController.dispose();
    _tableSearchFocusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<KotController>().fetchOrderTypes();

      // Fetch branches and set first branch as selected
      final branchController = Provider.of<BranchController>(
        context,
        listen: false,
      );
      await branchController.getBranches(context: context);

      if (branchController.branches.isNotEmpty && mounted) {
        final firstBranch = branchController.branches.first;
        final tableCount = firstBranch.tableCount ?? 0;
        final branchId = firstBranch.id;
        setState(() {
          _selectedBranchId = branchId;
          _tableCount = tableCount;
        });
        final kotController = context.read<KotController>();
        kotController.setTableList(
          List.generate(tableCount, (i) => 'T${i + 1}'),
        );
        // Fetch table statuses from API
        if (branchId != null && tableCount > 0) {
          kotController.fetchTableStatuses(
            tableCount: tableCount,
            branchId: branchId,
          );
        }
      }
    });
  }

  Future<void> _onRefresh() async {
    final kotController = context.read<KotController>();
    await kotController.fetchOrderTypes();
    if (_selectedBranchId != null && _tableCount > 0) {
      await kotController.fetchTableStatuses(
        tableCount: _tableCount,
        branchId: _selectedBranchId!,
      );
    }
  }

  void _toggleMergeMode() {
    setState(() {
      _isMergeMode = !_isMergeMode;
      if (_isMergeMode) {
        // Clear any previously selected table when entering merge mode
        selectedTableNotifier.value = '';
        context.read<KotController>().setSelectedTable('');
      } else {
        _mergeTables.clear();
        _primaryMergeTable = null;
      }
    });
  }

  void _toggleMergeTableSelection(String tableNo) {
    setState(() {
      if (_mergeTables.contains(tableNo)) {
        _mergeTables.remove(tableNo);
        if (_primaryMergeTable == tableNo) {
          _primaryMergeTable =
              _mergeTables.isNotEmpty ? _mergeTables.first : null;
        }
      } else {
        _mergeTables.add(tableNo);
        _primaryMergeTable ??= tableNo;
      }
    });
  }

  void _setPrimaryMergeTable(String tableNo) {
    if (_mergeTables.contains(tableNo)) {
      setState(() {
        _primaryMergeTable = tableNo;
      });
    }
  }

  void _exitMergeMode() {
    setState(() {
      _isMergeMode = false;
      _mergeTables.clear();
      _primaryMergeTable = null;
    });
  }

  final List<Map<String, dynamic>> statusLegend = [
    {
      'color': AppColors.lightGrey,
      'text': 'Empty',
      'icon': Icons.event_seat_outlined,
    },
    {
      'color': AppColors.yellow,
      'text': 'Occupied',
      'icon': Icons.people_outline,
    },
    {
      'color': AppColors.redColor,
      'text': 'Order Delay',
      'icon': Icons.timer_off_outlined,
    },
    {
      'color': AppColors.green,
      'text': 'Order Served',
      'icon': Icons.check_circle_outline,
    },
  ];

  // Helper to get color for a status
  Color _statusColor(String status, {bool isSelected = false}) {
    switch (status.toLowerCase()) {
      case 'occupied':
        return AppColors.yellow;
      case 'orderdelay':
        return AppColors.redColor;
      case 'orderserved':
        return AppColors.green;
      default:
        return isSelected ? AppColors.primaryBlueColor : AppColors.lightGrey;
    }
  }

  // Helper to get icon for a status
  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'occupied':
        return Icons.people_outline;
      case 'orderdelay':
        return Icons.timer_off_outlined;
      case 'orderserved':
        return Icons.check_circle_outline;
      default:
        return Icons.event_seat_outlined;
    }
  }

  // Check if table is empty based on status
  bool _isTableEmpty(String status) {
    return status.toLowerCase() == 'empty' || status.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: _isMergeMode ? "Merge Tables" : "Kitchen Order Ticket",
        showBackButton: true,
        centerTitle: false,
        callback: () {
          if (_isMergeMode) {
            _exitMergeMode();
            return;
          }
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
          );
        },
        actions: [
          if (_isMergeMode)
            GestureDetector(
              onTap: _exitMergeMode,
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.redColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.close, size: 16, color: AppColors.redColor),
                    const SizedBox(width: 4),
                    Text(
                      "Cancel",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.redColor,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
          // Branch Selector
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedBranchId,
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
                        final selectedBranch = branchController.branches
                            .firstWhere((b) => b.id == value);
                        final tableCount = selectedBranch.tableCount ?? 0;
                        setState(() {
                          _selectedBranchId = value;
                          _tableCount = tableCount;
                          selectedTableNotifier.value = '';
                        });
                        final kotController = context.read<KotController>();
                        kotController.setTableList(
                          List.generate(tableCount, (i) => 'T${i + 1}'),
                        );
                        // Fetch table statuses for the selected branch
                        if (tableCount > 0) {
                          kotController.fetchTableStatuses(
                            tableCount: tableCount,
                            branchId: value,
                          );
                        }
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: Consumer<KotController>(
        builder: (context, kotController, child) {
          if (_isMergeMode && kotController.isTableRequired) {
            return _buildMergeBottomBar(width, height);
          }
          return _buildBottomBar(width, height);
        },
      ),
      body: GestureDetector(
        onTap: () => _tableSearchFocusNode.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primaryBlueColor,
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              vertical: height * 0.015,
              horizontal: width * 0.03,
            ),
            child: Consumer<KotController>(
              builder: (context, kotController, child) {
                final showTables = kotController.isTableRequired;
                final isTablet = MediaQuery.of(context).size.shortestSide > 600;
                final sectionGap = isTablet ? 12.0 : height * 0.018;
                return Column(
                  children: [
                    if (!_isMergeMode) _buildOrderTypeCard(width, height),
                    if (!_isMergeMode) SizedBox(height: sectionGap),
                    if (showTables && _isMergeMode) _buildMergeInstructionCard(width, height),
                    if (showTables && _isMergeMode) SizedBox(height: sectionGap),
                    if (showTables) _buildSelectTableCard(width, height),
                  ],
                );
              },
            ),
          ),
        ),
        ),
      ),
    );
  }

  // ─── Bottom Bar ───────────────────────────────────────────
  Widget _buildBottomBar(double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isTablet ? 20 : width * 0.05,
            isTablet ? 10 : height * 0.015,
            isTablet ? 20 : width * 0.05,
            isTablet ? 8 : height * 0.012,
          ),
          child: SizedBox(
            width: double.infinity,
            height: isTablet ? 50 : height * 0.06,
            child: ElevatedButton.icon(
              onPressed: () {
                final kotController = context.read<KotController>();
                if (kotController.selectedOrderType == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 10),
                          const Text('Please select an order type'),
                        ],
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                if (kotController.isTableRequired && kotController.selectedTable == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 10),
                          const Text('Please select a table for Dine In orders'),
                        ],
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SelectItemScreen()),
                ).then((_) => _onRefresh());
              },
              icon: const Icon(
                Icons.add_circle_outline,
                size: 22,
                color: Colors.white,
              ),
              label: AppText(
                text: "Add Item",
                style: appTextStyle(15, FontWeight.w700, AppColors.whiteColor),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Order Type Icon Mapping ──────────────────────────────
  IconData _getOrderTypeIcon(String? name) {
    final lower = (name ?? '').toLowerCase();
    if (lower.contains('dine')) return Icons.restaurant;
    if (lower.contains('parcel')) return Icons.inventory_2_outlined;
    if (lower.contains('takeaway')) return Icons.takeout_dining;
    if (lower.contains('delivery')) return Icons.delivery_dining;
    return Icons.restaurant_menu;
  }

  // ─── Order Type Card ──────────────────────────────────────
  Widget _buildOrderTypeCard(double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            spreadRadius: 0,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 16 : width * 0.04,
          vertical: isTablet ? 12 : height * 0.018, 
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.restaurant_menu,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
                const SizedBox(width: 8),
                AppText(
                  text: "Order Type",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: isTablet ? 8 : height * 0.015),
            // Toggle buttons from API
            Consumer<KotController>(
              builder: (context, kotController, child) {
                if (kotController.isLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }

                if (kotController.orderTypes.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: AppText(
                        text: "No order types available",
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ),
                  );
                }

                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.fieldColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Builder(
                    builder: (context) {
                      final size = MediaQuery.of(context).size;
                      final isTablet = size.shortestSide > 600;
                      final isLandscape = size.width > size.height;
                      final orderTypeCount = kotController.orderTypes.length;
                      // Show all types in one row on tablet if possible
                      int orderCols = isTablet
                          ? (isLandscape ? orderTypeCount.clamp(3, 6) : orderTypeCount.clamp(3, 5))
                          : 3;
                      return GridView.count(
                    crossAxisCount: orderCols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: isTablet ? 3.5 : 2.8,
                    children: kotController.orderTypes.map((orderType) {
                      final isSelected =
                          kotController.selectedOrderType?.id == orderType.id;
                      return _orderTypeTab(
                        label: orderType.name ?? '',
                        icon: _getOrderTypeIcon(orderType.name),
                        orderType: orderType,
                        isSelected: isSelected,
                      );
                    }).toList(),
                  );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderTypeTab({
    required String label,
    required IconData icon,
    required OrderTypeResponseModel orderType,
    required bool isSelected,
  }) {
    final kotController = context.read<KotController>();

    return GestureDetector(
      onTap: () => kotController.setSelectedOrderType(orderType),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : AppColors.mediumGrey,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: AppText(
                text: label,
                style: appTextStyle(
                  12,
                  FontWeight.w700,
                  isSelected ? AppColors.whiteColor : AppColors.mediumGrey,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Select Table Card ────────────────────────────────────
  Widget _buildSelectTableCard(double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            spreadRadius: 0,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 16 : width * 0.04,
          vertical: isTablet ? 12 : height * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.grid_view_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
                const SizedBox(width: 8),
                AppText(
                  text: "Select Table",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                if (!_isMergeMode)
                  GestureDetector(
                    onTap: _toggleMergeMode,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightPurple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.lightPurple.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.merge_type_rounded,
                            size: 14,
                            color: AppColors.lightPurple,
                          ),
                          const SizedBox(width: 4),
                          AppText(
                            text: "Merge",
                            style: appTextStyle(
                              11,
                              FontWeight.w600,
                              AppColors.lightPurple,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Consumer<KotController>(
                  builder: (context, kotController, _) {
                    final selectedName = kotController.selectedOrderType?.name ?? '';
                    final lowerName = selectedName.toLowerCase();
                    final isDine = lowerName.contains('dine');
                    int displayCount = _tableCount;
                    if (isDine && kotController.tableStatuses.isNotEmpty) {
                      displayCount = kotController.tableStatuses
                          .where((ts) => (ts.tableType ?? '').toLowerCase() == lowerName)
                          .length;
                    }
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: AppText(
                        text: "$displayCount Tables",
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            SizedBox(height: isTablet ? 10 : height * 0.015),

            // Search
            SizedBox(
              height: isTablet ? 44 : height * 0.055,
              child: SearchFieldWidget(
                hintText: 'Search table...',
                controller: _tableSearchController,
                focusNode: _tableSearchFocusNode,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                onChanged: (value) {
                  setState(() {
                    _tableSearchQuery = value.trim().toLowerCase();
                  });
                },
                onClear: () {
                  _tableSearchController.clear();
                  _tableSearchFocusNode.unfocus();
                  setState(() {
                    _tableSearchQuery = '';
                  });
                },
              ),
            ),
            SizedBox(height: isTablet ? 10 : height * 0.015),

            // Status Legend
            _buildStatusLegend(width),
            SizedBox(height: isTablet ? 12 : height * 0.018),

            // Table Grid
            _buildTableGrid(),
          ],
        ),
      ),
    );
  }

  // ─── Status Legend ─────────────────────────────────────────
  Widget _buildStatusLegend(double width) {
    return Wrap(
      spacing: width * 0.02,
      runSpacing: 8,
      children: statusLegend.map((item) {
        final color = item['color'] as Color;
        final text = item['text'] as String;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color == AppColors.lightGrey
                ? AppColors.fieldColor
                : color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: color == AppColors.lightGrey
                  ? AppColors.mediumGrey.withOpacity(0.3)
                  : color.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color == AppColors.lightGrey
                      ? AppColors.mediumGrey
                      : color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              AppText(
                text: text,
                style: appTextStyle(
                  11,
                  FontWeight.w600,
                  color == AppColors.lightGrey ? AppColors.mediumGrey : color,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─── Table Grid ───────────────────────────────────────────
  Widget _buildTableGrid() {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > size.height;

    int crossAxisCount;
    if (isTablet && isLandscape) {
      crossAxisCount = width < 1200 ? 10 : 12;
    } else if (isTablet) {
      crossAxisCount = 8;
    } else if (width < 600) {
      crossAxisCount = 4;
    } else {
      crossAxisCount = 5;
    }

    final double spacing = isTablet ? 8 : width * 0.025;

    if (_tableCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(
                Icons.table_restaurant_outlined,
                size: 48,
                color: AppColors.mediumGrey.withOpacity(0.5),
              ),
              const SizedBox(height: 12),
              AppText(
                text: _selectedBranchId == null
                    ? "Select a branch to view tables"
                    : "No tables configured for this branch",
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.mediumGrey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Consumer<KotController>(
      builder: (context, kotController, child) {
        final tableStatuses = kotController.tableStatuses;

        // Build filtered list of table numbers based on selected order type's tableType
        final allTables = List.generate(_tableCount, (i) => 'T${i + 1}');
        final selectedOrderTypeName = kotController.selectedOrderType?.name ?? '';
        final lowerOrderType = selectedOrderTypeName.toLowerCase();
        final bool isDineType = lowerOrderType.contains('dine');

        // Filter tables by tableType when a Dine order type is selected
        final typeFilteredTables = isDineType
            ? allTables.where((t) {
                final tableStatus = tableStatuses.firstWhere(
                  (ts) => ts.tableNo == t,
                  orElse: () => TableStatusResponseModel(tableNo: t),
                );
                final tableType = (tableStatus.tableType ?? '').toLowerCase();
                return tableType == selectedOrderTypeName.toLowerCase();
              }).toList()
            : allTables;

        // Then apply search query filter
        final filteredTables = _tableSearchQuery.isEmpty
            ? typeFilteredTables
            : typeFilteredTables.where((t) {
                final tableNum = t.toLowerCase();
                // Match against table label (e.g. "t1", "t12")
                if (tableNum.contains(_tableSearchQuery)) return true;
                // Also match just the number part (e.g. "1", "12")
                final numPart = t.substring(1);
                if (numPart == _tableSearchQuery) return true;
                return false;
              }).toList();

        if (filteredTables.isEmpty) {
          final emptyMessage = _tableSearchQuery.isNotEmpty
              ? 'No tables match "$_tableSearchQuery"'
              : isDineType
                  ? 'No tables available for $selectedOrderTypeName'
                  : 'No tables available';
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 48,
                    color: AppColors.mediumGrey.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: emptyMessage,
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ValueListenableBuilder(
          valueListenable: selectedTableNotifier,
          builder: (context, selectedTable, child) {
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: 1,
              ),
              itemCount: filteredTables.length,
              itemBuilder: (context, index) {
                final tableNo = filteredTables[index];

                // Find status from API response, default to Empty
                final tableStatus = tableStatuses.firstWhere(
                  (t) => t.tableNo == tableNo,
                  orElse: () => TableStatusResponseModel(
                    tableNo: tableNo,
                    status: 'Empty',
                  ),
                );

                final status = tableStatus.status ?? 'Empty';
                final isEmpty = _isTableEmpty(status);
                final isSelected = selectedTable == tableNo;
                final isMergeSelected = _mergeTables.contains(tableNo);
                final isPrimary = _primaryMergeTable == tableNo;
                final color = _isMergeMode && isMergeSelected
                    ? AppColors.lightPurple
                    : _statusColor(status, isSelected: isSelected);
                final icon = _statusIcon(status);
                final bool useWhiteText =
                    !isEmpty || isSelected || (_isMergeMode && isMergeSelected);

                return GestureDetector(
                  onTap: () {
                    _tableSearchFocusNode.unfocus();
                    if (_isMergeMode) {
                      // In merge mode: only allow selecting empty tables
                      if (isEmpty) {
                        _toggleMergeTableSelection(tableNo);
                      }
                      return;
                    }
                    if (isEmpty) {
                      selectedTableNotifier.value = tableNo;
                      context.read<KotController>().setSelectedTable(tableNo, tableName: tableStatus.tableName);
                    } else {
                      // Navigate to running KOT screen for occupied tables
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RunningKotScreen(
                            tableNo: tableNo,
                            tableName: tableStatus.tableName,
                            branchId: _selectedBranchId,
                          ),
                        ),
                      ).then((_) => _onRefresh());
                    }
                  },
                  onLongPress: _isMergeMode && isMergeSelected
                      ? () => _showSetPrimaryDialog(tableNo)
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(14),
                      border: _isMergeMode && isMergeSelected
                          ? Border.all(
                              color: isPrimary
                                  ? Colors.white
                                  : AppColors.lightPurple.withOpacity(0.6),
                              width: isPrimary ? 3 : 2,
                            )
                          : isSelected && isEmpty
                              ? Border.all(
                                  color: AppColors.primaryBlueColor
                                      .withOpacity(0.5),
                                  width: 2,
                                )
                              : Border.all(
                                  color: isEmpty
                                      ? AppColors.mediumGrey.withOpacity(0.15)
                                      : Colors.transparent,
                                  width: 1,
                                ),
                      boxShadow: [
                        if (_isMergeMode && isMergeSelected)
                          BoxShadow(
                            color: AppColors.lightPurple.withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          )
                        else if (!isEmpty || isSelected)
                          BoxShadow(
                            color: color.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        else
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isMergeMode && isMergeSelected
                                      ? Icons.merge_type_rounded
                                      : icon,
                                  size: 20,
                                  color: useWhiteText
                                      ? Colors.white.withOpacity(0.85)
                                      : AppColors.mediumGrey.withOpacity(0.6),
                                ),
                                const SizedBox(height: 4),
                                AppText(
                                  text: tableStatus.tableName ?? tableNo,
                                  style: appTextStyle(
                                    13,
                                    FontWeight.w700,
                                    useWhiteText
                                        ? AppColors.whiteColor
                                        : AppColors.primaryTextColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (tableStatus.tableType != null) ...[
                                  const SizedBox(height: 2),
                                  AppText(
                                    text: tableStatus.tableType!,
                                    style: appTextStyle(
                                      8,
                                      FontWeight.w500,
                                      useWhiteText
                                          ? Colors.white.withOpacity(0.7)
                                          : AppColors.mediumGrey,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                // Show "Primary" label for primary merge table
                                if (_isMergeMode && isPrimary) ...[
                                  const SizedBox(height: 2),
                                  AppText(
                                    text: 'Primary',
                                    style: appTextStyle(
                                      8,
                                      FontWeight.w700,
                                      Colors.white,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        // Merge selection checkmark
                        if (_isMergeMode && isMergeSelected)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.check,
                                size: 12,
                                color: AppColors.lightPurple,
                              ),
                            ),
                          ),
                        // Dim occupied tables in merge mode
                        if (_isMergeMode && !isEmpty)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ─── Merge Instruction Card ───────────────────────────────
  Widget _buildMergeInstructionCard(double width, double height) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.lightPurple.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.lightPurple.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.018,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.lightPurple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.merge_type_rounded,
                    size: 20,
                    color: AppColors.lightPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Merge Tables",
                        style: appTextStyle(
                          14,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AppText(
                        text: "Select 2 or more empty tables to merge",
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_mergeTables.isNotEmpty) ...[
              SizedBox(height: height * 0.012),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: AppColors.lightPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: appTextStyle(
                            11,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                          children: [
                            const TextSpan(
                              text: 'Selected: ',
                            ),
                            TextSpan(
                              text: (_mergeTables.toList()..sort()).join(', '),
                              style: appTextStyle(
                                11,
                                FontWeight.w700,
                                AppColors.lightPurple,
                              ),
                            ),
                            if (_primaryMergeTable != null) ...[
                              const TextSpan(text: '  •  Primary: '),
                              TextSpan(
                                text: _primaryMergeTable!,
                                style: appTextStyle(
                                  11,
                                  FontWeight.w700,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Merge Bottom Bar ─────────────────────────────────────
  Widget _buildMergeBottomBar(double width, double height) {
    final canMerge = _mergeTables.length >= 2;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.05,
            height * 0.012,
            width * 0.05,
            height * 0.012,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Selected count
              if (_mergeTables.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: AppText(
                          text: "${_mergeTables.length} tables selected",
                          style: appTextStyle(
                            12,
                            FontWeight.w600,
                            AppColors.lightPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Merge button
              SizedBox(
                width: double.infinity,
                height: height * 0.06,
                child: ElevatedButton.icon(
                  onPressed:
                      canMerge ? () => _showMergeConfirmationDialog() : null,
                  icon: Icon(
                    Icons.merge_type_rounded,
                    size: 22,
                    color: canMerge ? Colors.white : AppColors.mediumGrey,
                  ),
                  label: AppText(
                    text: canMerge
                        ? "Merge ${_mergeTables.length} Tables"
                        : "Select at least 2 tables",
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      canMerge ? AppColors.whiteColor : AppColors.mediumGrey,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        canMerge ? AppColors.lightPurple : AppColors.fieldColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Merge Confirmation Dialog ────────────────────────────
  void _showMergeConfirmationDialog() {
    final sortedTables = _mergeTables.toList()..sort();
    final primary = _primaryMergeTable ?? sortedTables.first;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.whiteColor,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.merge_type_rounded,
                  size: 32,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(height: 16),
              AppText(
                text: "Merge Tables?",
                style: appTextStyle(
                  18,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Text(
                  "All orders from the selected tables will be combined into one.",
                  style: appTextStyle(
                    13,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ).copyWith(overflow: TextOverflow.visible),
                  textAlign: TextAlign.center,
                  softWrap: true,
                ),
              ),
              const SizedBox(height: 20),
              // Tables to merge
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.fieldColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppText(
                          text: "Merging: ",
                          style: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                        AppText(
                          text: sortedTables.join(' + '),
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.primaryBlueColor,
                        ),
                        const SizedBox(width: 4),
                        AppText(
                          text: "Primary Table: ",
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                        AppText(
                          text: primary,
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.borderColor,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: AppText(
                          text: "Cancel",
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _performMerge();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: AppText(
                          text: "Merge",
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.whiteColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Set Primary Table Dialog ─────────────────────────────
  void _showSetPrimaryDialog(String tableNo) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.star_rounded,
              size: 22,
              color: AppColors.primaryBlueColor,
            ),
            const SizedBox(width: 8),
            AppText(
              text: "Set Primary Table",
              style: appTextStyle(
                16,
                FontWeight.w700,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: AppText(
          text:
              "Set $tableNo as the primary table? All orders will be merged into this table.",
          style: appTextStyle(
            13,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: AppText(
              text: "Cancel",
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.mediumGrey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _setPrimaryMergeTable(tableNo);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: AppText(
              text: "Set Primary",
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.whiteColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Perform Merge ────────────────────────────────────────
  void _performMerge() {
    final sortedTables = _mergeTables.toList()..sort();
    final primary = _primaryMergeTable ?? sortedTables.first;

    // TODO: Call backend API when available

    // Set the primary table and all merged tables in the controller
    final kotController = context.read<KotController>();
    kotController.setSelectedTable(primary);
    kotController.setMergedTables(sortedTables);
    selectedTableNotifier.value = primary;

    // Exit merge mode
    _exitMergeMode();

    // Navigate to Select Item Screen
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SelectItemScreen()),
    ).then((_) => _onRefresh());
  }
}
