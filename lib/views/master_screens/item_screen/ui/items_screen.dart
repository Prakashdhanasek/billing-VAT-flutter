import 'dart:async';

import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/ui/items_movement_History.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/widgets/movement_date_filter_sheet.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/widgets/add_item_dialog.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/widgets/update_item_dialog.dart';

import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadItems();
      context.read<ItemsController>().fetchAllPermissions(context: context);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final controller = Provider.of<ItemsController>(context, listen: false);
      if (!controller.isLoadingMore && controller.hasNextPage) {
        controller.loadMoreItems(context: context);
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      final controller = Provider.of<ItemsController>(context, listen: false);
      controller.searchItems(value, context: context);
    });
  }

  Future<void> _loadItems() async {
    final controller = Provider.of<ItemsController>(context, listen: false);
    // Load branches via BranchController
    final branchController = Provider.of<BranchController>(context, listen: false);
    await branchController.getBranches(context: context);
    // Set the first branch before fetching items so API includes branchId
    if (branchController.branches.isNotEmpty) {
      controller.setInitialBranch(branchController.branches.first.id);
    }
    // Clear any previous search and fetch full list
    await controller.clearSearch(context: context);
  }

  Future<void> _showMovementHistoryWithFilter(
      BuildContext context, int itemId) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const MovementDateFilterSheet(),
    );

    if (result != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ItemsMovementHistory(
            id: itemId,
            fromDate: result['fromDate'],
            toDate: result['toDate'],
          ),
        ),
      );
    }
  }

  void _showDeleteConfirmDialog(BuildContext context, ItemsResponseModel item) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: AppText(
            text: 'Delete Item',
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: AppText(
            text: 'Are you sure you want to delete "${item.itemName}"?',
            style: appTextStyle(
              14,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                final controller = Provider.of<ItemsController>(
                  context,
                  listen: false,
                );
                controller.deleteItems(
                  itemId: item.id?.toString() ?? '',
                  context: context,
                );
              },
              child: AppText(
                text: 'Delete',
                style: appTextStyle(14, FontWeight.w600, Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        backgroundColor: AppColors.whiteColor,
        centerTitle: false,
        title: "Items",
        showBackButton: true,
        callback: () {
          final controller = Provider.of<NavigationController>(
            context,
            listen: false,
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            controller.clearSubMenu();
          });
        },
        actions: [
          // Branch Selector (same as POS Sales)
          Consumer2<ItemsController, BranchController>(
            builder: (context, itemsController, branchController, child) {
              final selectedBranchId = itemsController.selectedBranch;
              return Container(
                margin: EdgeInsets.only(right: 12),
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedBranchId,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.store_rounded,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        SizedBox(width: 4),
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
                            SizedBox(width: 4),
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
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      _searchController.clear();
                      _debounce?.cancel();
                      itemsController.setBranch(value, context: context);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Consumer<ItemsController>(
        builder: (context, provider, child) {
          final hasManageInventoryPermission =
              provider.getAllPermissions.isNotEmpty &&
              provider.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'MANAGE_INVENTORY' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!hasManageInventoryPermission) {
            return SizedBox.shrink();
          }

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AddItemDialog()),
              ).then((_) {
                context.read<BranchController>().getBranches(context: context);
              });
            },
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),

      body: Consumer<ItemsController>(
        builder: (context, controller, child) {
          return Padding(
            padding: EdgeInsets.symmetric(
              vertical: isTablet ? 16 : height * 0.015,
              horizontal: isTablet ? 24 : width * 0.05,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: isTablet ? 50 : height * 0.06,
                        child: SearchFieldWidget(
                          controller: _searchController,
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          backgroundColor: AppColors.whiteColor,
                          hintText: 'Search Items...',
                          cursorColor: AppColors.primaryBlueColor,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                              spreadRadius: 0,
                            ),
                          ],
                          onChanged: (value) {
                            _onSearchChanged(value);
                          },
                          onClear: () {
                            _searchController.clear();
                            _debounce?.cancel();
                            controller.clearSearch(context: context);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: controller.isLoading
                      ? SizedBox.shrink()
                      : controller.filteredItems.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                controller.searchQuery.isEmpty
                                    ? Icons.inventory_2_outlined
                                    : Icons.search_off,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: controller.searchQuery.isEmpty
                                    ? "No items found"
                                    : "No items match your search",
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.mediumGrey,
                                ),
                              ),
                              if (controller.searchQuery.isNotEmpty) ...[
                                SizedBox(height: height * 0.01),
                                TextButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    _debounce?.cancel();
                                    controller.clearSearch(context: context);
                                  },
                                  child: AppText(
                                    text: "Clear search",
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w600,
                                      AppColors.primaryBlueColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : isTablet && isLandscape
                      ? GridView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.only(bottom: height * 0.1),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 12,
                            childAspectRatio: 2.8,
                          ),
                          itemCount: controller.filteredItems.length +
                              (controller.hasNextPage ? 1 : 0),
                          itemBuilder: (context, index) {
                              // Show loading indicator at the end
                              if (index == controller.filteredItems.length) {
                                return Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: height * 0.02,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.primaryBlueColor,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final item = controller.filteredItems[index];
                              return _buildItemCard(item, height, width, isTablet);
                          },
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              controller.refreshItems(context: context),
                          color: AppColors.primaryBlueColor,
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.only(bottom: height * 0.1),
                            itemCount: controller.filteredItems.length +
                                (controller.hasNextPage ? 1 : 0),
                            itemBuilder: (context, index) {
                              // Show loading indicator at the end
                              if (index == controller.filteredItems.length) {
                                return Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: height * 0.02,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.primaryBlueColor,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final item = controller.filteredItems[index];

                              return _buildItemCard(item, height, width, isTablet);
                            },
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildItemCard(ItemsResponseModel item, double height, double width, bool isTablet) {
    return Padding(
      padding: EdgeInsets.only(top: height * 0.015),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UpdateItemDialog(item: item),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.withOpacity(0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 16 : width * 0.04),
            child: Column(
              children: [
                // Item Name Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item Icon
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryBlueColor,
                            AppColors.primaryBlueColor.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: AppText(
                          text: item.itemName != null && item.itemName!.isNotEmpty
                              ? item.itemName![0].toUpperCase()
                              : 'N',
                          style: appTextStyle(18, FontWeight.w700, Colors.white),
                        ),
                      ),
                    ),
                    SizedBox(width: isTablet ? 12 : width * 0.03),

                    // Item Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  text: item.itemName?.capitalizeFirst() ?? 'N/A',
                                  style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                margin: EdgeInsets.only(left: isTablet ? 8 : width * 0.02),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 8 : width * 0.02,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.lightGrey,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  text: item.categoryName ?? 'N/A',
                                  style: appTextStyle(10, FontWeight.w600, AppColors.primaryBlueColor),
                                ),
                              ),
                              Container(
                                margin: EdgeInsets.only(left: isTablet ? 8 : width * 0.02),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 8 : width * 0.02,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: (item.isActive == true)
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: (item.isActive == true) ? Colors.green : Colors.red,
                                    width: 0.5,
                                  ),
                                ),
                                child: AppText(
                                  text: (item.isActive == true) ? 'Active' : 'Inactive',
                                  style: appTextStyle(
                                    10,
                                    FontWeight.w600,
                                    (item.isActive == true) ? Colors.green[700]! : Colors.red[700]!,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          AppText(
                            text: "${(item.itemCode?.isNotEmpty == true) ? item.itemCode : 'N/A'} | ${(item.barcode?.isNotEmpty == true) ? item.barcode : 'N/A'}",
                            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                          ),
                          SizedBox(height: 2),
                          Row(
                            children: [
                              AppText(
                                text: "Cost : ${(item.cost ?? 0).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}",
                                style: appTextStyle(11, FontWeight.w500, Colors.red[700]!),
                              ),
                              SizedBox(width: 8),
                              AppText(
                                text: "|",
                                style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                              ),
                              SizedBox(width: 8),
                              AppText(
                                text: "Tax : ${item.tax}%",
                                style: appTextStyle(11, FontWeight.w500, Colors.black),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Popup Menu
                    Consumer<ItemsController>(
                      builder: (context, provider, child) {
                        final hasManageInventoryPermission =
                            provider.getAllPermissions.isNotEmpty &&
                            provider.getAllPermissions[0].permissions?.any(
                              (permission) =>
                                  permission.permissionCode == 'MANAGE_INVENTORY' &&
                                  permission.isGranted == true,
                            ) == true;

                        if (!hasManageInventoryPermission) {
                          return SizedBox.shrink();
                        }

                        return SizedBox(
                          width: 24,
                          height: 24,
                          child: PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.more_vert_outlined,
                              color: AppColors.mediumGrey,
                              size: 20,
                            ),
                            color: AppColors.whiteColor,
                            onSelected: (String value) {
                              if (value == 'edit') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => UpdateItemDialog(item: item),
                                  ),
                                );
                              } else if (value == 'history') {
                                _showMovementHistoryWithFilter(context, item.id ?? 0);
                              } else if (value == 'delete') {
                                _showDeleteConfirmDialog(context, item);
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              PopupMenuItem<String>(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, color: AppColors.primaryBlueColor),
                                    SizedBox(width: 8),
                                    AppText(
                                      text: 'Edit',
                                      style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'history',
                                child: Row(
                                  children: [
                                    Icon(Icons.history, color: AppColors.primaryBlueColor),
                                    SizedBox(width: 8),
                                    AppText(
                                      text: 'Movement History',
                                      style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red),
                                    SizedBox(width: 8),
                                    AppText(
                                      text: 'Delete',
                                      style: appTextStyle(14, FontWeight.w500, Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),

                SizedBox(height: height * 0.015),

                // Quick Stats Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildQuickStatFixed(
                      'Stock',
                      _getStockDisplay(item),
                      Icons.calendar_today_outlined,
                    ),
                    _buildDivider(),
                    _buildQuickStatFixed(
                      'Purchase Rate',
                      "${item.purchaseRate.toString()} - ${(item.purchaseGstType ?? '').substring(0, (item.purchaseGstType ?? '').length < 3 ? (item.purchaseGstType ?? '').length : 3)}",
                      Icons.shopping_cart_outlined,
                      valueColor: Colors.green[700],
                    ),
                    _buildDivider(),
                    _buildQuickStatFixed(
                      'Sale Rate',
                      "${item.salesRate.toString()} - ${(item.saleGstType ?? '').substring(0, (item.saleGstType ?? '').length < 3 ? (item.saleGstType ?? '').length : 3)}",
                      Icons.sell_outlined,
                      valueColor: Colors.green[700],
                    ),
                    _buildDivider(),
                    _buildQuickStatFixed(
                      'MRP',
                      item.mrp.toString(),
                      Icons.attach_money_outlined,
                      valueColor: Colors.green[700],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Fixed width stat (for Date)
  Widget _buildQuickStatFixed(
    String label,
    String value,
    IconData icon, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: label,
              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
            ),
            AppText(
              text: value,
              style: appTextStyle(
                12,
                FontWeight.w600,
                valueColor ?? AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Get stock display for items - shows total variant stock for feature variants
  String _getStockDisplay(ItemsResponseModel item) {
    // variantType 2 = Feature variant (separate stock per variant)
    if (item.variantType == 2 && 
        item.hasVariants == true && 
        item.variants != null && 
        item.variants!.isNotEmpty) {
      // Calculate total stock from all variants
      final totalStock = item.variants!.fold<num>(
        0,
        (sum, variant) => sum + (variant.stock ?? 0),
      );
      return totalStock.toString();
    }
    // For other types (None or Qty variant), show parent stock
    return item.stock.toString();
  }

  // Full text stat (for Branch - shows complete text)

  Widget _buildDivider() {
    return Container(
      height: 30,
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: 12),
      color: Colors.grey[200],
    );
  }
}
