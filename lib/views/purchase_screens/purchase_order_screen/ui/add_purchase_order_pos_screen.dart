import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_tablet_cart_panel.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/menu_item_card.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/plans_pricing_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/ui/generate_purchase_order_screen.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddPurchaseOrderPosScreen extends StatefulWidget {
  const AddPurchaseOrderPosScreen({super.key});

  @override
  State<AddPurchaseOrderPosScreen> createState() =>
      _AddPurchaseOrderPosScreenState();
}

class _AddPurchaseOrderPosScreenState extends State<AddPurchaseOrderPosScreen> {
  int selectedCategoryIndex = 0;
  bool _isNavigatingToGenerate = false;
  PurchaseOrderController? _controller;
  int? _selectedBranchId;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _controller = Provider.of<PurchaseOrderController>(
        context,
        listen: false,
      );
      // Fetch branches first
      final branchController = Provider.of<BranchController>(
        context,
        listen: false,
      );
      await branchController.getBranches(context: context);

      if (branchController.branches.isNotEmpty && mounted) {
        setState(() {
          _selectedBranchId = branchController.branches.first.id;
        });
        _controller?.setSelectedBranchId(_selectedBranchId);
      }

      // Fetch categories list and initial items with branchId
      await _controller?.fetchPosCategories(context: context);
      await _controller?.fetchCategoryItems(context: context, categoryId: 0);
    });
  }

  /// Handle scroll to load more items
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _controller?.loadMoreCategoryItems(context: context);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _categoryScrollController.dispose();
    if (!_isNavigatingToGenerate && _controller != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller?.clearCart();
      });
    }
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final controller = Provider.of<PurchaseOrderController>(context, listen: false);
    final branchController = Provider.of<BranchController>(context, listen: false);
    await Future.wait([
      controller.fetchPosCategories(context: context),
      branchController.getBranches(context: context),
    ]);
    // Reload items for the currently selected category
    final categoryId = _getSelectedCategoryId(controller);
    await controller.fetchCategoryItems(context: context, categoryId: categoryId);
  }

  String _getImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    if (imageUrl.startsWith('/data/') || imageUrl.startsWith('/storage/') ||
        imageUrl.contains('/cache/') || imageUrl.contains('/app_flutter/')) {
      return imageUrl;
    }
    if (imageUrl.startsWith('/')) {
      return '${ApiEndpoint.baseUrl}$imageUrl';
    }
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  void _showQuantityDialog(
    BuildContext context,
    dynamic item,
    double currentQuantity,
  ) {
    final TextEditingController quantityController = TextEditingController(
      text: currentQuantity % 1 == 0
          ? currentQuantity.toInt().toString()
          : currentQuantity.toString(),
    );

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: AppText(
            text: "Enter Quantity",
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: item.itemName ?? 'Item',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
              SizedBox(height: 16),
              TextField(
                controller: quantityController,
                keyboardType:
                    TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: AppColors.primaryBlueColor,
                      width: 2,
                    ),
                  ),
                ),
                onSubmitted: (value) {
                  final qty = double.tryParse(value);
                  if (qty != null && qty > 0) {
                    final controller = Provider.of<PurchaseOrderController>(
                      context,
                      listen: false,
                    );
                    controller.setItemQuantity(item.id, qty);
                    Navigator.pop(dialogContext);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = double.tryParse(quantityController.text);
                if (qty != null && qty > 0) {
                  final controller = Provider.of<PurchaseOrderController>(
                    context,
                    listen: false,
                  );
                  controller.setItemQuantity(item.id, qty);
                  Navigator.pop(dialogContext);
                } else if (qty == 0) {
                  final controller = Provider.of<PurchaseOrderController>(
                    context,
                    listen: false,
                  );
                  controller.removeFromCart(item.id);
                  Navigator.pop(dialogContext);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: AppText(
                text: "Update",
                style: appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showVariantSelectionDialog(
    BuildContext context,
    dynamic item,
    PurchaseOrderController controller,
  ) {
    final variants = item.variants as List<dynamic>?;
    if (variants == null || variants.isEmpty) {
      controller.addToCart(item, context);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return _PurchaseOrderVariantSelectionSheet(
          item: item,
          variants: variants,
          controller: controller,
          getImageUrl: _getImageUrl,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Consumer<PurchaseOrderController>(
      builder: (context, controller, child) {
        final posCategories = controller.posCategories;
        final menuItems = controller.posCategoryItems;

        // Calculate total item count from "All" category or sum of all
        final totalItemCount = posCategories.isNotEmpty &&
                posCategories.first.categoryCode == "ALL"
            ? posCategories.first.itemCount ?? 0
            : posCategories.fold(0, (sum, cat) => sum + (cat.itemCount ?? 0));

        final bool isTablet = width >= 600;
        final bool isLandscape =
            MediaQuery.of(context).orientation == Orientation.landscape;
        final bool useTabletSplitLayout = isTablet && isLandscape;

        // For tablet landscape split layout, items area takes 60% of screen width
        final double itemsAreaWidth =
            useTabletSplitLayout ? width * 0.6 : width;
        double sidebarWidth = isTablet
            ? (isLandscape
                ? (itemsAreaWidth > 900 ? 200.0 : 170.0)
                : (width > 900 ? 190.0 : 160.0))
            : width * 0.22;
        double contentWidth = itemsAreaWidth - sidebarWidth;

        return Scaffold(
          bottomNavigationBar:
              useTabletSplitLayout ? null : _buildBottomBar(),
          appBar: CustomAppBar(
            title: "Purchase Order Menu",
            centerTitle: useTabletSplitLayout,
            titleWidget: useTabletSplitLayout
                ? SizedBox(
                    height: 40,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      backgroundColor: Colors.grey.shade100,
                      hintText: 'Search products....',
                      cursorColor: AppColors.primaryBlueColor,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                        if (value.trim().length >= 2) {
                          controller.searchItems(
                              context: context, query: value.trim());
                        } else if (value.trim().isEmpty) {
                          final categoryId =
                              _getSelectedCategoryId(controller);
                          controller.fetchCategoryItems(
                              context: context, categoryId: categoryId);
                        }
                      },
                      onClear: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                        final categoryId =
                            _getSelectedCategoryId(controller);
                        controller.fetchCategoryItems(
                            context: context, categoryId: categoryId);
                      },
                    ),
                  )
                : null,
            actions: [
              Consumer<BranchController>(
                builder: (context, branchController, child) {
                  return Container(
                    margin: EdgeInsets.only(right: 12),
                    padding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                            Icon(Icons.store_rounded,
                                size: 16, color: Colors.grey.shade600),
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
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: Colors.grey.shade600, size: 18),
                        selectedItemBuilder: (context) {
                          return branchController.branches.map((branch) {
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.store_rounded,
                                    size: 16,
                                    color: AppColors.primaryBlueColor),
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
                          if (controller.totalItems > 0) {
                            controller.clearCart();
                          }
                          setState(() {
                            _selectedBranchId = value;
                          });
                          controller.setSelectedBranchId(value);
                          // Re-fetch categories and items for the new branch
                          controller.fetchPosCategories(context: context);
                          setState(() {
                            selectedCategoryIndex = 0;
                            _searchQuery = '';
                            _searchController.clear();
                          });
                          controller.fetchCategoryItems(
                            context: context,
                            categoryId: 0,
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: useTabletSplitLayout
              ? Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: _buildTabletLandscapeItemsArea(
                        controller: controller,
                        posCategories: posCategories,
                        menuItems: menuItems,
                        totalItemCount: totalItemCount,
                        height: height,
                        width: width,
                      ),
                    ),
                    SizedBox(
                      width: width * 0.4,
                      height: height,
                      child: PurchaseOrderTabletCartPanel(
                        selectedBranchId: _selectedBranchId,
                      ),
                    ),
                  ],
                )
              : _buildItemsArea(
                  controller: controller,
                  posCategories: posCategories,
                  menuItems: menuItems,
                  totalItemCount: totalItemCount,
                  sidebarWidth: sidebarWidth,
                  contentWidth: contentWidth,
                  width: width,
                  height: height,
                  isLandscape: isLandscape,
                ),
        );
      },
    );
  }

  Widget _buildItemsArea({
    required PurchaseOrderController controller,
    required List<dynamic> posCategories,
    required List<dynamic> menuItems,
    required int totalItemCount,
    required double sidebarWidth,
    required double contentWidth,
    required double width,
    required double height,
    required bool isLandscape,
  }) {
    return Row(
            children: [
              // Category Sidebar
              SizedBox(
                width: sidebarWidth,
                height: height,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right:
                          BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade300,
                        offset: const Offset(2, 0),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: height * 0.015,
                      horizontal: 8,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Categories",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildCategoryItem(
                                index: 0,
                                name: "All",
                                count: totalItemCount,
                                isSelected: selectedCategoryIndex == 0,
                              ),
                              ...List.generate(posCategories.length, (index) {
                                final cat = posCategories[index];
                                // Skip the "ALL" entry if it's the first one
                                if (cat.categoryCode == "ALL") {
                                  return SizedBox.shrink();
                                }
                                final adjustedIndex = posCategories
                                        .take(index + 1)
                                        .where((c) => c.categoryCode != "ALL")
                                        .length;
                                return _buildCategoryItem(
                                  index: adjustedIndex,
                                  name: cat.categoryName ?? 'Category',
                                  count: cat.itemCount ?? 0,
                                  isSelected:
                                      selectedCategoryIndex == adjustedIndex,
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Menu Items Grid
              SizedBox(
                width: contentWidth,
                height: height,
                child: Container(
                  color: Colors.grey.shade50,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      SizedBox(
                        height: height * 0.06,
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
                            setState(() {
                              _searchQuery = value;
                            });
                            // Use server-side search API
                            if (value.trim().length >= 2) {
                              controller.searchItems(
                                context: context,
                                query: value.trim(),
                              );
                            } else if (value.trim().isEmpty) {
                              final categoryId = selectedCategoryIndex == 0
                                  ? 0
                                  : _getSelectedCategoryId(controller);
                              controller.fetchCategoryItems(
                                context: context,
                                categoryId: categoryId,
                              );
                            }
                          },
                          onClear: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                            final categoryId = selectedCategoryIndex == 0
                                ? 0
                                : _getSelectedCategoryId(controller);
                            controller.fetchCategoryItems(
                              context: context,
                              categoryId: categoryId,
                            );
                          },
                        ),
                      ),
                      SizedBox(height: height * 0.015),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primaryBlueColor,
                          onRefresh: _onRefresh,
                          child: controller.isLoadingItems && menuItems.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: height * 0.5,
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primaryBlueColor,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : menuItems.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: height * 0.5,
                                    child: Center(
                                      child: AppText(
                                        text: _searchQuery.isNotEmpty
                                            ? "No items found for '$_searchQuery'"
                                            : "No items available",
                                        style: appTextStyle(
                                          16,
                                          FontWeight.w500,
                                          AppColors.hintTextColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : SingleChildScrollView(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.only(
                                    bottom: height * 0.02),
                                    child: Column(
                                      children: [
                                        Align(
                                      alignment: Alignment.topLeft,
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.start,
                                        runAlignment: WrapAlignment.start,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.start,
                                        children: List.generate(
                                            menuItems.length, (index) {
                                          final item = menuItems[index];

                                          int crossAxisCount;
                                          if (width > 1200) {
                                            crossAxisCount = isLandscape ? 7 : 6;
                                          } else if (width > 900) {
                                            crossAxisCount = isLandscape ? 6 : 5;
                                          } else if (width > 600) {
                                            crossAxisCount = isLandscape ? 5 : 4;
                                          } else {
                                            crossAxisCount = 3;
                                          }

                                          double cardWidth = (contentWidth -
                                                  (crossAxisCount - 1) * 8 -
                                                  24) /
                                              crossAxisCount;

                                          // Fixed height for cards (MenuItemCard uses Expanded internally)
                                          double cardHeight = cardWidth * 1.4;

                                          return SizedBox(
                                            width: cardWidth,
                                            height: cardHeight,
                                            child: MenuItemCard(
                                              imageUrl: _getImageUrl(
                                                  item.imageUrl),
                                              itemName: controller
                                                  .getItemDisplayName(item),
                                              price: (item
                                                          .gstInPurchaseRate ??
                                                      item.purchaseRate ??
                                                      0)
                                                  .toDouble(),
                                              quantity: controller
                                                  .getItemQuantity(item.id)
                                                  .toDouble(),
                                              hasVariants:
                                                  (item.hasVariants ??
                                                          false) &&
                                                      item.variantType == 2,
                                              onTap: () {
                                                if (item.hasVariants ==
                                                        true &&
                                                    item.variantType == 2 &&
                                                    item.variants != null &&
                                                    item.variants!
                                                        .isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                    context,
                                                    item,
                                                    controller,
                                                  );
                                                } else {
                                                  controller.addToCart(
                                                      item, context);
                                                }
                                              },
                                              onIncrement: () {
                                                if (item.hasVariants ==
                                                        true &&
                                                    item.variantType == 2 &&
                                                    item.variants != null &&
                                                    item.variants!
                                                        .isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                    context,
                                                    item,
                                                    controller,
                                                  );
                                                } else {
                                                  controller.addToCart(
                                                      item, context);
                                                }
                                              },
                                              onDecrement: () {
                                                controller
                                                    .removeFromCart(item.id);
                                              },
                                              onQuantityTap: controller
                                                          .getItemQuantity(
                                                              item.id) >
                                                      0
                                                  ? () =>
                                                      _showQuantityDialog(
                                                        context,
                                                        item,
                                                        controller
                                                            .getItemQuantity(
                                                                item.id),
                                                      )
                                                  : null,
                                            ),
                                          );
                                        }),
                                      ),
                                    ),
                                        // Loading more indicator
                                        if (controller.isLoadingItems && menuItems.isNotEmpty)
                                          Padding(
                                            padding: EdgeInsets.symmetric(vertical: 16),
                                            child: Center(
                                              child: SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors.primaryBlueColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        // End of list indicator
                                        if (!controller.hasNextPage && menuItems.isNotEmpty && !controller.isLoadingItems)
                                          Padding(
                                            padding: EdgeInsets.symmetric(vertical: 12),
                                            child: Center(
                                              child: AppText(
                                                text: "All items loaded",
                                                style: appTextStyle(
                                                  12,
                                                  FontWeight.w400,
                                                  AppColors.hintTextColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
  }

  /// Tablet landscape: horizontal category chips + GridView of items
  Widget _buildTabletLandscapeItemsArea({
    required PurchaseOrderController controller,
    required List<dynamic> posCategories,
    required List<dynamic> menuItems,
    required int totalItemCount,
    required double height,
    required double width,
  }) {
    return Container(
      color: Colors.grey.shade50,
      child: Column(
        children: [
          // Horizontal category tabs
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListView(
              controller: _categoryScrollController,
              scrollDirection: Axis.horizontal,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _buildHorizontalCategoryChip(
                  index: 0,
                  name: "All",
                  count: totalItemCount,
                  isSelected: selectedCategoryIndex == 0,
                  controller: controller,
                ),
                ...List.generate(posCategories.length, (index) {
                  final cat = posCategories[index];
                  if (cat.categoryCode == "ALL") {
                    return const SizedBox.shrink();
                  }
                  final adjustedIndex = posCategories
                      .take(index + 1)
                      .where((c) => c.categoryCode != "ALL")
                      .length;
                  return _buildHorizontalCategoryChip(
                    index: adjustedIndex,
                    name: cat.categoryName ?? 'Category',
                    count: cat.itemCount ?? 0,
                    isSelected: selectedCategoryIndex == adjustedIndex,
                    controller: controller,
                  );
                }),
              ],
            ),
          ),
          // Search bar
          // (moved to AppBar titleWidget in tablet landscape mode)
          // Product grid
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryBlueColor,
              onRefresh: _onRefresh,
              child: controller.isLoadingItems && menuItems.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primaryBlueColor))
                  : menuItems.isEmpty
                      ? Center(
                          child: AppText(
                            text: _searchQuery.isNotEmpty
                                ? "No items found for '$_searchQuery'"
                                : "No items available",
                            style: appTextStyle(
                                16, FontWeight.w500, AppColors.hintTextColor),
                          ),
                        )
                      : GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: width * 0.6 > 900
                                ? 7
                                : width * 0.6 > 700
                                    ? 6
                                    : 5,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: menuItems.length +
                              (controller.isLoadingItems ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= menuItems.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryBlueColor,
                                    ),
                                  ),
                                ),
                              );
                            }
                            final item = menuItems[index];
                            return MenuItemCard(
                              imageUrl: _getImageUrl(item.imageUrl),
                              itemName: controller.getItemDisplayName(item),
                              price: (item.gstInPurchaseRate ??
                                      item.purchaseRate ??
                                      0)
                                  .toDouble(),
                              quantity: controller
                                  .getItemQuantity(item.id)
                                  .toDouble(),
                              hasVariants: (item.hasVariants ?? false) &&
                                  item.variantType == 2,
                              onTap: () {
                                if (item.hasVariants == true &&
                                    item.variantType == 2 &&
                                    item.variants != null &&
                                    item.variants!.isNotEmpty) {
                                  _showVariantSelectionDialog(
                                      context, item, controller);
                                } else {
                                  controller.addToCart(item, context);
                                }
                              },
                              onIncrement: () {
                                if (item.hasVariants == true &&
                                    item.variantType == 2 &&
                                    item.variants != null &&
                                    item.variants!.isNotEmpty) {
                                  _showVariantSelectionDialog(
                                      context, item, controller);
                                } else {
                                  controller.addToCart(item, context);
                                }
                              },
                              onDecrement: () =>
                                  controller.removeFromCart(item.id),
                              onQuantityTap:
                                  controller.getItemQuantity(item.id) > 0
                                      ? () => _showQuantityDialog(
                                            context,
                                            item,
                                            controller.getItemQuantity(item.id),
                                          )
                                      : null,
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalCategoryChip({
    required int index,
    required String name,
    required int count,
    required bool isSelected,
    required PurchaseOrderController controller,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedCategoryIndex = index;
            _searchQuery = '';
            _searchController.clear();
          });
          final categoryId =
              index == 0 ? 0 : _getSelectedCategoryId(controller);
          controller.fetchCategoryItems(
              context: context, categoryId: categoryId);
          _scrollCategoryIntoView(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlueColor : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryBlueColor
                  : Colors.grey.shade300,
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
                : [],
          ),
          child: Center(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.primaryTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scrollCategoryIntoView(int index) {
    if (!_categoryScrollController.hasClients) return;
    const double estimatedChipWidth = 90.0;
    final targetOffset = index * estimatedChipWidth;
    final maxOffset = _categoryScrollController.position.maxScrollExtent;
    final viewportWidth =
        _categoryScrollController.position.viewportDimension;
    final scrollTo =
        (targetOffset - viewportWidth / 2 + estimatedChipWidth / 2)
            .clamp(0.0, maxOffset);
    _categoryScrollController.animateTo(
      scrollTo,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// Get the selected category ID based on current selection index
  int _getSelectedCategoryId(PurchaseOrderController controller) {
    if (selectedCategoryIndex == 0) return 0;
    final nonAllCategories = controller.posCategories
        .where((c) => c.categoryCode != "ALL")
        .toList();
    if (selectedCategoryIndex - 1 < nonAllCategories.length) {
      return nonAllCategories[selectedCategoryIndex - 1].id ?? 0;
    }
    return 0;
  }

  Widget _buildCategoryItem({
    required int index,
    required String name,
    required int count,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategoryIndex = index;
          _searchQuery = '';
          _searchController.clear();
        });
        // Fetch items for the selected category
        final controller = Provider.of<PurchaseOrderController>(
          context,
          listen: false,
        );
        final categoryId = index == 0 ? 0 : _getSelectedCategoryId(controller);
        controller.fetchCategoryItems(
          context: context,
          categoryId: categoryId,
        );
      },
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 4),
        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: isSelected
              ? Border.all(color: AppColors.primaryBlueColor, width: 1.5)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 2),
            Text(
              "($count)",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = width >= 600;

    return Consumer<PurchaseOrderController>(
      builder: (context, controller, child) {
        return Container(
          width: width,
          decoration: const BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey,
                offset: Offset(0, -2),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(
            vertical: isTablet ? 12 : height * 0.025,
            horizontal: isTablet ? 20 : width * 0.05,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppText(
                    text: "Items:",
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text:
                        controller.totalItems.toString().padLeft(2, '0'),
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(width: width * 0.04),
                  SizedBox(
                    height: 20,
                    child: VerticalDivider(
                      color: AppColors.hintTextColor,
                      thickness: 1.2,
                    ),
                  ),
                  SizedBox(width: width * 0.04),
                  AppText(
                    text: "Qty",
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: controller.totalQuantity
                        .toString()
                        .padLeft(2, '0'),
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  AppText(
                    text:
                        "₹ ${controller.simpleTotal.toStringAsFixed(0)}/-",
                    style: appTextStyle(
                      18,
                      FontWeight.w800,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.005),
              Divider(
                color: AppColors.hintTextColor.withOpacity(0.6),
                thickness: 1,
              ),
              SizedBox(height: height * 0.005),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: () async {
                        if (controller.totalItems == 0) {
                          NotifySnackBar.show(
                            'Please select at least one item',
                            SnackBarType.Fail,
                          );
                          return;
                        }

                        // Check branch-level subscription before proceeding
                        final planController = Provider.of<PlanController>(context, listen: false);
                        final subscriptionResult = await planController.checkSubscription(context: context);

                        if (subscriptionResult != null && subscriptionResult.branchSubscriptions != null) {
                          final branchSub = subscriptionResult.branchSubscriptions!.firstWhere(
                            (b) => b.branchId == _selectedBranchId,
                            orElse: () => subscriptionResult.branchSubscriptions!.first,
                          );

                          if (branchSub.hasActiveSubscription != true) {
                            if (!mounted) return;
                            _showBranchSubscriptionDialog(branchSub.branchName ?? 'this branch');
                            return;
                          }
                        }

                        _isNavigatingToGenerate = true;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                GeneratePurchaseOrderScreen(
                              branchId: _selectedBranchId,
                            ),
                          ),
                        ).then((_) {
                          if (mounted) {
                            _isNavigatingToGenerate = false;
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            vertical: height * 0.015),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryBlueColor,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: AppText(
                            text: "Next",
                            style: appTextStyle(
                              15,
                              FontWeight.w700,
                              AppColors.whiteColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.02),
            ],
          ),
        );
      },
    );
  }

  void _showBranchSubscriptionDialog(String branchName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: Colors.orange,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Subscription Required',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'The branch "$branchName" does not have an active subscription. Please subscribe to a plan to continue.',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black54,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PlansPricingScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'View Plan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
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
  }
}

/// Variant Selection Sheet for Purchase Order
class _PurchaseOrderVariantSelectionSheet extends StatefulWidget {
  final dynamic item;
  final List<dynamic> variants;
  final PurchaseOrderController controller;
  final String Function(String?) getImageUrl;

  const _PurchaseOrderVariantSelectionSheet({
    required this.item,
    required this.variants,
    required this.controller,
    required this.getImageUrl,
  });

  @override
  State<_PurchaseOrderVariantSelectionSheet> createState() =>
      _PurchaseOrderVariantSelectionSheetState();
}

class _PurchaseOrderVariantSelectionSheetState
    extends State<_PurchaseOrderVariantSelectionSheet> {
  Map<int, double> variantQuantities = {};

  @override
  void initState() {
    super.initState();
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      final cartItemId = widget.item.id * 10000 + variantId;
      final existingQty = widget.controller.getItemQuantity(cartItemId);
      variantQuantities[variantId] = existingQty;
    }
  }

  void _incrementVariant(int variantId, dynamic variant) {
    final currentQty = variantQuantities[variantId] ?? 0;
    setState(() {
      variantQuantities[variantId] = currentQty + 1;
    });
  }

  void _decrementVariant(int variantId) {
    setState(() {
      final currentQty = variantQuantities[variantId] ?? 0;
      if (currentQty > 0) {
        variantQuantities[variantId] = currentQty - 1;
      }
    });
  }

  void _saveToCart() {
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      final newQty = variantQuantities[variantId] ?? 0;
      final cartItemId = widget.item.id * 10000 + variantId;
      final existingQty = widget.controller.getItemQuantity(cartItemId);

      if (newQty != existingQty) {
        if (newQty > 0) {
          widget.controller.setVariantItemQuantity(
            widget.item,
            variant,
            newQty,
            context,
          );
        } else if (existingQty > 0) {
          widget.controller.removeFromCart(cartItemId);
        }
      }
    }
    Navigator.pop(context);
  }

  bool get hasAnyQuantity {
    return variantQuantities.values.any((qty) => qty > 0);
  }

  String? _capitalize(String? text) {
    if (text == null || text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.getImageUrl(widget.item.imageUrl);

    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: imageUrl.isNotEmpty
                      ? _isLocalFile(imageUrl)
                          ? Image.file(
                              File(imageUrl),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    color: Colors.grey.shade400,
                                    size: 26,
                                  ),
                                );
                              },
                            )
                          : CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) {
                                return Center(
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    color: Colors.grey.shade400,
                                    size: 26,
                                  ),
                                );
                              },
                            )
                      : Center(
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: Colors.grey.shade400,
                            size: 26,
                          ),
                        ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: _capitalize(widget.item.itemName) ??
                          'Select Variant',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    AppText(
                      text: "Select variant",
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          ...widget.variants.map((variant) {
            final variantId = variant.id ?? 0;
            final variantName = variant.name ?? 'Unknown';
            final itemPurchaseRate =
                (widget.item.gstInPurchaseRate ??
                        widget.item.purchaseRate ??
                        0)
                    .toDouble();
            final multiplier = (variant.multiplier ?? 1).toDouble();
            final variantPurchaseRate = variant.purchaseRate != null
                ? variant.purchaseRate!.toDouble()
                : itemPurchaseRate * multiplier;
            final quantity = variantQuantities[variantId] ?? 0;
            final hasQuantity = quantity > 0;

            return Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasQuantity
                      ? AppColors.primaryBlueColor
                      : Colors.grey.shade200,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: hasQuantity
                                ? AppColors.primaryBlueColor
                                    .withOpacity(0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: AppText(
                            text: _capitalize(variantName) ?? 'N/A',
                            style: appTextStyle(
                              13,
                              FontWeight.w600,
                              hasQuantity
                                  ? AppColors.primaryBlueColor
                                  : AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        AppText(
                          text:
                              "₹${variantPurchaseRate.toStringAsFixed(variantPurchaseRate % 1 == 0 ? 0 : 2)}",
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasQuantity)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => _decrementVariant(variantId),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.remove,
                                color: AppColors.primaryTextColor,
                                size: 18),
                          ),
                        ),
                        Container(
                          width: 40,
                          alignment: Alignment.center,
                          child: AppText(
                            text: quantity % 1 == 0
                                ? quantity.toInt().toString()
                                : quantity.toStringAsFixed(1),
                            style: appTextStyle(
                              15,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              _incrementVariant(variantId, variant),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.add,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    )
                  else
                    GestureDetector(
                      onTap: () =>
                          _incrementVariant(variantId, variant),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child:
                            Icon(Icons.add, color: Colors.white, size: 18),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          SizedBox(height: 16),
          GestureDetector(
            onTap: hasAnyQuantity ? _saveToCart : null,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: hasAnyQuantity
                    ? AppColors.primaryBlueColor
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    color: hasAnyQuantity
                        ? Colors.white
                        : Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  AppText(
                    text: "Add to Cart",
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      hasAnyQuantity
                          ? Colors.white
                          : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
