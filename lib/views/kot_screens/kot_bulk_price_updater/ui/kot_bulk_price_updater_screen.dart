import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/controller/kot_bulk_price_updater_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/widget/kot_bulk_price_filter_dialog.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/widget/kot_bulk_price_item_card.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class KotBulkPriceUpdaterScreen extends StatefulWidget {
  const KotBulkPriceUpdaterScreen({super.key});

  @override
  State<KotBulkPriceUpdaterScreen> createState() =>
      _KotBulkPriceUpdaterScreenState();
}

class _KotBulkPriceUpdaterScreenState extends State<KotBulkPriceUpdaterScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = Provider.of<KotBulkPriceUpdaterController>(
        context,
        listen: false,
      );

      // Always reset search and filters when entering the screen
      _searchController.clear();
      controller.clearFilters();

      final branchController = Provider.of<BranchController>(context, listen: false);

      // Fetch branches if not already loaded
      if (branchController.branches.isEmpty) {
        await branchController.getBranches(context: context);
      }

      // Set default branchId from KotController or first branch
      final kotController = Provider.of<KotController>(context, listen: false);
      final defaultBranchId = kotController.selectedBranchId ??
          (branchController.branches.isNotEmpty ? branchController.branches.first.id : null);
      controller.setBranchId(defaultBranchId);

      controller.fetchCategories(context: context);
      await controller.fetchOrderTypes();
      if (controller.selectedOrderType != null && mounted) {
        controller.fetchItems();
      }
    });

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final controller = Provider.of<KotBulkPriceUpdaterController>(
        context,
        listen: false,
      );
      if (!controller.isLoading && controller.hasMorePages) {
        controller.fetchItems(loadMore: true);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: false,
        title: "Bulk Price Updater",
        showBackButton: true,
        actions: [
          Consumer2<BranchController, KotBulkPriceUpdaterController>(
            builder: (context, branchController, bulkController, child) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: branchController.branches.any((b) => b.id == bulkController.branchId)
                        ? bulkController.branchId
                        : null,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.store_rounded, size: 16, color: Colors.grey.shade600),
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
                    icon: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade600, size: 18),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.store_rounded, size: 16, color: AppColors.primaryBlueColor),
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
                      if (value != null && value != bulkController.branchId) {
                        bulkController.setBranchId(value);
                        bulkController.fetchItems();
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
            // ── Order Type Tabs ──
            _buildOrderTypeTabs(height, width),
 
            SizedBox(height: height * 0.012),

            // ── Search and Filter Row ──
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Items...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        final controller =
                            Provider.of<KotBulkPriceUpdaterController>(
                          context,
                          listen: false,
                        );
                        controller.setSearchQuery(value);
                        controller.fetchItems();
                      },
                      onClear: () {
                        _searchController.clear();
                        final controller =
                            Provider.of<KotBulkPriceUpdaterController>(
                          context,
                          listen: false,
                        );
                        controller.setSearchQuery('');
                        controller.fetchItems();
                      },
                    ),
                  ),
                ),
                // Filter button
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => const KotBulkPriceFilterDialog(),
                    );
                  },
                  child: Container(
                    height: height * 0.06,
                    width: width * 0.12,
                    margin: EdgeInsets.only(left: width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: height * 0.01),

            // ── Active Category Filter Chip ──
            Consumer<KotBulkPriceUpdaterController>(
              builder: (context, controller, _) {
                if (controller.selectedCategoryName == null) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(bottom: height * 0.005),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          controller.clearFilters(refresh: true);
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: width * 0.02,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppText(
                                text: controller.selectedCategoryName!,
                                style: appTextStyle(
                                  11,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              SizedBox(width: width * 0.01),
                              Icon(
                                Icons.close,
                                size: 14,
                                color: AppColors.primaryBlueColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // ── Items List ──
            Expanded(
              child: Consumer<KotBulkPriceUpdaterController>(
                builder: (context, controller, child) {
                  if (controller.isLoading && controller.items.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (controller.selectedOrderType == null) {
                    return Center(
                      child: AppText(
                        text: 'Select an order type to view items',
                        style: appTextStyle(
                          16,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    );
                  }

                  final displayItems = controller.filteredItems;

                  if (displayItems.isEmpty) {
                    return Center(
                      child: AppText(
                        text: 'No items found',
                        style: appTextStyle(
                          16,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () =>
                        controller.fetchItems(),
                    child: ListView.builder(
                      controller: _scrollController,
                      itemCount: displayItems.length +
                          (controller.hasMorePages ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= displayItems.length) {
                          return Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: height * 0.02,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final item = displayItems[index];
                        return Padding(
                          padding: EdgeInsets.only(top: height * 0.012),
                          child: KotBulkPriceItemCard(
                            bulkPriceItem: item,
                            onPriceChanged: (newPrice) =>
                                controller.updateItemPrice(index, newPrice),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ── Save Button ──
      bottomNavigationBar: Consumer<KotBulkPriceUpdaterController>(
        builder: (context, controller, _) {
          final hasChanges = controller.items.any(
            (item) => item.newSalesRate != item.currentSalesRate,
          );

          if (!hasChanges) return const SizedBox.shrink();

          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.015,
            ),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => controller.resetAllPrices(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.primaryBlueColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: AppText(
                        text: 'Reset',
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
                      onPressed: controller.isLoading
                          ? null
                          : () =>
                              controller.saveUpdatedPrices(context: context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: AppText(
                        text: 'Save Changes',
                        style: appTextStyle(16, FontWeight.w600, Colors.white),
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

  // ── Order Type Horizontal Tabs ──
  Widget _buildOrderTypeTabs(double height, double width) {
    return Consumer<KotBulkPriceUpdaterController>(
      builder: (context, controller, _) {
        if (controller.orderTypes.isEmpty) {
          return const SizedBox.shrink();
        }

        return SizedBox(
          height: height * 0.045,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: controller.orderTypes.length,
            separatorBuilder: (_, __) => SizedBox(width: width * 0.025),
            itemBuilder: (context, index) {
              final orderType = controller.orderTypes[index];
              final isSelected =
                  orderType.id == controller.selectedOrderType?.id;

              return GestureDetector(
                onTap: () =>
                    controller.setSelectedOrderType(orderType, context),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryBlueColor
                        : AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryBlueColor
                          : Colors.grey[300]!,
                      width: 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primaryBlueColor.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: AppText(
                      text: orderType.name ?? '',
                      style: appTextStyle(
                        13,
                        FontWeight.w600,
                        isSelected ? Colors.white : AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
