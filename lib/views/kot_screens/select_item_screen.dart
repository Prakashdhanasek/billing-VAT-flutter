import 'dart:io';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/add_items_to_kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/generate_kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/kot_tablet_cart_panel.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/menu_item_card.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class SelectItemScreen extends StatefulWidget {
  const SelectItemScreen({super.key});

  @override
  State<SelectItemScreen> createState() => _SelectItemScreenState();
}

class _SelectItemScreenState extends State<SelectItemScreen> {
  int selectedCategoryIndex = 0;
  bool _isNavigatingToGenerate = false;
  bool _isNavigatingToAddItems = false;
  KotController? _kotController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final controller = Provider.of<KotController>(context, listen: false);
      _kotController = controller;

      final branchController = Provider.of<BranchController>(
        context,
        listen: false,
      );

      // Fetch categories and branches in parallel
      await Future.wait([
        controller.fetchKotCategories(context: context),
        branchController.getBranches(context: context),
      ]);

      if (!mounted) return;

      // Set first branch as selected if available
      if (branchController.branches.isNotEmpty &&
          controller.selectedBranchId == null) {
        controller.setSelectedBranchId(branchController.branches.first.id);
      }

      // Fetch initial items using KOT search API (categoryId=0 means All)
      await controller.kotSearchItems(context: context, categoryId: 0);
    });
  }

  /// Handle scroll to load more items
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _kotController?.loadMoreCategoryItems(context: context);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _categoryScrollController.dispose();
    if (!_isNavigatingToGenerate && !_isNavigatingToAddItems && _kotController != null) {
      final controller = _kotController!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.resetItemsAndCart();
      });
    }
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final controller = Provider.of<KotController>(context, listen: false);
    await controller.fetchKotCategories(context: context);
    final categoryId = _getSelectedCategoryId(controller);
    await controller.kotSearchItems(
      context: context,
      query: _searchQuery,
      categoryId: categoryId,
    );
  }

  /// Get the selected category ID based on current selection index
  int _getSelectedCategoryId(KotController controller) {
    if (selectedCategoryIndex == 0) return 0;
    final nonAllCategories = controller.posCategories
        .where((c) => c.categoryCode != "ALL")
        .toList();
    if (selectedCategoryIndex - 1 < nonAllCategories.length) {
      return nonAllCategories[selectedCategoryIndex - 1].id ?? 0;
    }
    return 0;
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

  void _showVariantSelectionDialog(
    BuildContext context,
    dynamic item,
    KotController controller,
  ) {
    final variants = item.variants as List<dynamic>?;
    if (variants == null || variants.isEmpty) {
      controller.addToCart(item);
      return;
    }

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _KotVariantSelectionSheet(
                item: item,
                variants: variants,
                controller: controller,
                getImageUrl: _getImageUrl,
              ),
            ),
          );
        },
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (bottomSheetContext) {
          return _KotVariantSelectionSheet(
            item: item,
            variants: variants,
            controller: controller,
            getImageUrl: _getImageUrl,
          );
        },
      );
    }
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
    final kotController = Provider.of<KotController>(context, listen: false);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: AppText(
            text: "Enter Quantity",
            style: appTextStyle(
                18, FontWeight.w700, AppColors.primaryTextColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: item.itemName ?? 'Item',
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.mediumGrey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: quantityController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  hintText: 'e.g., 1.25',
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
                    kotController.setItemQuantity(item.id, qty);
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
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = double.tryParse(quantityController.text);
                if (qty != null && qty > 0) {
                  kotController.setItemQuantity(item.id, qty);
                  Navigator.pop(dialogContext);
                } else if (qty == 0) {
                  kotController.removeFromCart(item.id);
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
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;
    final isTabletLandscape = isTablet && isLandscape;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        final posCategories = controller.posCategories;
        final menuItems = controller.posCategoryItems;
        final selectedBranchId = controller.selectedBranchId;

        // Calculate total item count from "All" category or sum of all
        final totalItemCount = posCategories.isNotEmpty &&
                posCategories.first.categoryCode == "ALL"
            ? posCategories.first.itemCount ?? 0
            : posCategories.fold(
                0, (sum, cat) => sum + (cat.itemCount ?? 0));

        // Responsive layout
        double sidebarWidth = isTablet ? (isLandscape ? 180 : width * 0.22) : width * 0.22;
        double contentWidth = width - sidebarWidth;

        return Scaffold(
          bottomNavigationBar: isTablet ? null : _itemTotalButton(),
          appBar: CustomAppBar(
            title: "Select Items",
            centerTitle: isTablet,
            titleWidget: isTablet
                ? SizedBox(
                    height: 40,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      backgroundColor: Colors.grey.shade100,
                      hintText: 'Search Items...',
                      cursorColor: AppColors.primaryBlueColor,
                      onChanged: (value) {
                        setState(() { _searchQuery = value; });
                        final categoryId = _getSelectedCategoryId(controller);
                        if (value.trim().length >= 2) {
                          controller.kotSearchItems(
                            context: context,
                            query: value.trim(),
                            categoryId: categoryId,
                          );
                        } else if (value.trim().isEmpty) {
                          controller.kotSearchItems(
                            context: context,
                            categoryId: categoryId,
                          );
                        }
                      },
                      onClear: () {
                        _searchController.clear();
                        setState(() { _searchQuery = ''; });
                        final categoryId = _getSelectedCategoryId(controller);
                        controller.kotSearchItems(
                          context: context,
                          categoryId: categoryId,
                        );
                      },
                    ),
                  )
                : null,
            actions: [
              // Branch Selector
              Consumer<BranchController>(
                builder: (context, branchController, child) {
                  return Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: branchController.branches.any((b) => b.id == selectedBranchId)
                            ? selectedBranchId
                            : null,
                        isDense: true,
                        hint: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.store_rounded,
                                size: 16, color: Colors.grey.shade600),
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
                          controller.setSelectedBranchId(value);
                          controller.fetchKotCategories(context: context);
                          setState(() {
                            selectedCategoryIndex = 0;
                            _searchQuery = '';
                            _searchController.clear();
                          });
                          controller.kotSearchItems(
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
          body: isTablet
              ? _buildTabletLandscapeBody(
                  context, controller, posCategories, menuItems,
                  isTablet, width, height, totalItemCount)
              : Row(
            children: [
              // Category Section
              Container(
                width: sidebarWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    right: BorderSide(
                        color: Colors.grey.shade200, width: 1),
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
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.015,
                    horizontal: 8,
                  ),
                  children: [
                    const Text(
                      "Categories",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // "All" category
                    _buildCategoryItem(
                      index: 0,
                      name: "All",
                      count: totalItemCount,
                      isSelected: selectedCategoryIndex == 0,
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
              ),

              // Menu Items Section
              Expanded(
                child: Container(
                  color: Colors.grey.shade50,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      // Search Field (phone only — on tablet it's in the AppBar)
                      if (!isTablet) ...[                      SizedBox(
                        height: height * 0.06,
                        child: SearchFieldWidget(
                          controller: _searchController,
                          padding: const EdgeInsets.symmetric(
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
                            final categoryId =
                                _getSelectedCategoryId(controller);
                            if (value.trim().length >= 2) {
                              controller.kotSearchItems(
                                context: context,
                                query: value.trim(),
                                categoryId: categoryId,
                              );
                            } else if (value.trim().isEmpty) {
                              controller.kotSearchItems(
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
                            final categoryId =
                                _getSelectedCategoryId(controller);
                            controller.kotSearchItems(
                              context: context,
                              categoryId: categoryId,
                            );
                          },
                        ),
                      ),
                      SizedBox(height: height * 0.015),
                      ],

                      // Items Grid with pagination
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primaryBlueColor,
                          onRefresh: _onRefresh,
                          child: controller.isLoadingItems &&
                                  menuItems.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    SizedBox(
                                      height: height * 0.5,
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          color:
                                              AppColors.primaryBlueColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : menuItems.isEmpty
                                  ? ListView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      children: [
                                        SizedBox(
                                          height: height * 0.5,
                                          child: Center(
                                            child: AppText(
                                              text: _searchQuery
                                                      .isNotEmpty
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
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: EdgeInsets.only(
                                          bottom: height * 0.02),
                                      child: Column(
                                        children: [
                                          Align(
                                            alignment:
                                                Alignment.topLeft,
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              alignment:
                                                  WrapAlignment.start,
                                              runAlignment:
                                                  WrapAlignment.start,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment
                                                      .start,
                                              children: List.generate(
                                                  menuItems.length,
                                                  (index) {
                                                final item =
                                                    menuItems[index];

                                                int crossAxisCount;
                                                if (isTablet && isLandscape) {
                                                  crossAxisCount = contentWidth > 900 ? 7 : 6;
                                                } else if (isTablet) {
                                                  crossAxisCount = 5;
                                                } else if (width > 1200) {
                                                  crossAxisCount = 5;
                                                } else if (width >
                                                    900) {
                                                  crossAxisCount = 4;
                                                } else if (width >
                                                    600) {
                                                  crossAxisCount = 3;
                                                } else {
                                                  crossAxisCount = 3;
                                                }

                                                double cardWidth = (contentWidth -
                                                        (crossAxisCount -
                                                                1) *
                                                            8 -
                                                        24) /
                                                    crossAxisCount;
                                                double cardHeight =
                                                    isTablet ? cardWidth * 1.18 : cardWidth * 1.4;

                                                return SizedBox(
                                                  width: cardWidth,
                                                  height: cardHeight,
                                                  child: MenuItemCard(
                                                    imageUrl:
                                                        _getImageUrl(
                                                            item.imageUrl),
                                                    itemName: controller
                                                        .getItemDisplayName(
                                                            item)
                                                        .capitalizeFirst(),
                                                    price: (item.gstInSalesRate ??
                                                            item.salesRate ??
                                                            0)
                                                        .toDouble(),
                                                    quantity: controller
                                                        .getItemQuantity(
                                                            item.id),
                                                    hasVariants:
                                                        item.hasVariants ??
                                                            false,
                                                    isSmallScreen: !isTablet && width < 380,
                                                    isTablet: isTablet,
                                                    onTap: () {
                                                      if (item.hasVariants == true &&
                                                          item.variants != null &&
                                                          item.variants!.isNotEmpty) {
                                                        _showVariantSelectionDialog(
                                                            context, item, controller);
                                                      } else {
                                                        controller.addToCart(item);
                                                      }
                                                    },
                                                    onIncrement: () {
                                                      if (item.hasVariants == true &&
                                                          item.variants != null &&
                                                          item.variants!.isNotEmpty) {
                                                        _showVariantSelectionDialog(
                                                            context, item, controller);
                                                      } else {
                                                        controller.addToCart(item);
                                                      }
                                                    },
                                                    onDecrement: () {
                                                      controller
                                                          .removeFromCart(
                                                              item.id!);
                                                    },
                                                    onQuantityTap: controller
                                                                .getItemQuantity(
                                                                    item.id) >
                                                            0
                                                        ? () => _showQuantityDialog(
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
                                          if (controller
                                                  .isLoadingItems &&
                                              menuItems.isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                      vertical: 16),
                                              child: Center(
                                                child: SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors
                                                        .primaryBlueColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          // End of list indicator
                                          if (!controller.hasNextPage &&
                                              menuItems.isNotEmpty &&
                                              !controller
                                                  .isLoadingItems)
                                            Padding(
                                              padding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                      vertical: 12),
                                              child: Center(
                                                child: AppText(
                                                  text:
                                                      "All items loaded",
                                                  style: appTextStyle(
                                                    12,
                                                    FontWeight.w400,
                                                    AppColors
                                                        .hintTextColor,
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
          ),
        );
      },
    );
  }

  // ==================== TABLET LANDSCAPE LAYOUT ====================

  Widget _buildTabletLandscapeBody(
    BuildContext context,
    KotController controller,
    List<dynamic> posCategories,
    List<dynamic> menuItems,
    bool isTablet,
    double width,
    double height,
    int totalItemCount,
  ) {
    final isLandscape = width > height;
    final leftWidth = width * (isLandscape ? 0.6 : 0.55);

    return Row(
      children: [
        // LEFT: Horizontal categories + Products grid
        Expanded(
          flex: isLandscape ? 6 : 55,
          child: Container(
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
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
                          isSelected:
                              selectedCategoryIndex == adjustedIndex,
                          controller: controller,
                        );
                      }),
                    ],
                  ),
                ),

                // Products grid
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
                                  style: appTextStyle(16, FontWeight.w500,
                                      AppColors.hintTextColor),
                                ),
                              )
                            : GridView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: isLandscape
                                      ? (leftWidth > 900 ? 7 : leftWidth > 700 ? 6 : 5)
                                      : (leftWidth > 600 ? 5 : 4),
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                  childAspectRatio: isLandscape ? 0.85 : 0.82,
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
                                          child:
                                              CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors
                                                      .primaryBlueColor),
                                        ),
                                      ),
                                    );
                                  }
                                  final item = menuItems[index];
                                  return MenuItemCard(
                                    imageUrl:
                                        _getImageUrl(item.imageUrl),
                                    itemName: controller
                                        .getItemDisplayName(item)
                                        .capitalizeFirst(),
                                    price: (item.gstInSalesRate ??
                                                item.salesRate ??
                                                0)
                                            .toDouble(),
                                    quantity: controller
                                        .getItemQuantity(item.id),
                                    hasVariants:
                                        item.hasVariants ?? false,
                                    onTap: () {
                                      if (item.hasVariants == true &&
                                          item.variants != null &&
                                          item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(
                                            context,
                                            item,
                                            controller);
                                      } else {
                                        controller.addToCart(item);
                                      }
                                    },
                                    onIncrement: () {
                                      if (item.hasVariants == true &&
                                          item.variants != null &&
                                          item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(
                                            context,
                                            item,
                                            controller);
                                      } else {
                                        controller.addToCart(item);
                                      }
                                    },
                                    onDecrement: () => controller
                                        .removeFromCart(item.id!),
                                    onQuantityTap: controller
                                                .getItemQuantity(
                                                    item.id) >
                                            0
                                        ? () => _showQuantityDialog(
                                              context,
                                              item,
                                              controller
                                                  .getItemQuantity(
                                                      item.id),
                                            )
                                        : null,
                                  );
                                },
                              ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // RIGHT: Cart panel with full billing functionality
        Expanded(
          flex: isLandscape ? 4 : 45,
          child: const KotTabletCartPanel(),
        ),
      ],
    );
  }

  Widget _buildHorizontalCategoryChip({
    required int index,
    required String name,
    required int count,
    required bool isSelected,
    required KotController controller,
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
          controller.kotSearchItems(
            context: context,
            categoryId: categoryId,
          );
          _scrollCategoryIntoView(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.white,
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
                      color: AppColors.primaryBlueColor
                          .withValues(alpha: 0.3),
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
                color: isSelected
                    ? Colors.white
                    : AppColors.primaryTextColor,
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
    final maxOffset =
        _categoryScrollController.position.maxScrollExtent;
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
        final controller = Provider.of<KotController>(
          context,
          listen: false,
        );
        final categoryId =
            index == 0 ? 0 : _getSelectedCategoryId(controller);
        controller.kotSearchItems(
          context: context,
          categoryId: categoryId,
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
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
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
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

  // Bottom navigation bar
  Widget _itemTotalButton() {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Consumer<KotController>(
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
            vertical: height * 0.025,
            horizontal: width * 0.05,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Items & Quantity Row
              Row(
                children: [
                  AppText(
                    text: "Items:",
                    style: appTextStyle(
                        15, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: controller.totalItems
                        .toString()
                        .padLeft(2, '0'),
                    style: appTextStyle(
                        15, FontWeight.w700, AppColors.primaryTextColor),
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
                        15, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: controller.totalQuantity % 1 == 0
                        ? controller.totalQuantity
                            .toInt()
                            .toString()
                            .padLeft(2, '0')
                        : controller.totalQuantity.toStringAsFixed(2),
                    style: appTextStyle(
                        15, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  const Spacer(),
                  AppText(
                    text:
                        "₹ ${controller.totalAmount.toStringAsFixed(0)}/-",
                    style: appTextStyle(
                        18, FontWeight.w800, AppColors.primaryTextColor),
                  ),
                ],
              ),

              SizedBox(height: height * 0.005),

              Divider(
                color: AppColors.hintTextColor.withOpacity(0.6),
                thickness: 1,
              ),

              SizedBox(height: height * 0.005),

              // Hold & Next Buttons
              Row(
                children: [
                  // Hold Button
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: height * 0.018),
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: AppColors.primaryBlueColor, width: 2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: AppText(
                            text: "Cancel",
                            style: appTextStyle(15, FontWeight.w700,
                                AppColors.primaryBlueColor),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Next Button
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: () async {
                        if (controller.totalItems == 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Colors.white),
                                  const SizedBox(width: 10),
                                  const Text(
                                      'Please select at least one item'),
                                ],
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        if (controller.isTableRequired && controller.selectedTable == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Colors.white),
                                  const SizedBox(width: 10),
                                  const Text(
                                      'Please select a table for Dine In orders'),
                                ],
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final isAddingToExistingKot =
                            controller.selectedKotId != null;

                        if (isAddingToExistingKot) {
                          _isNavigatingToAddItems = true;
                          final added = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const AddItemsToKotScreen(),
                            ),
                          );

                          if (mounted) {
                            _isNavigatingToAddItems = false;
                            if (added == true) {
                              Navigator.pop(context);
                            }
                          }
                          return;
                        }

                        _isNavigatingToGenerate = true;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const GenerateKotScreen(),
                          ),
                        ).then((_) {
                          if (mounted) {
                            _isNavigatingToGenerate = false;
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            vertical: height * 0.018),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.primaryBlueColor,
                              width: 2),
                        ),
                        child: Center(
                          child: AppText(
                            text: controller.selectedKotId != null
                                ? "Next"
                                : "Next",
                            style: appTextStyle(15, FontWeight.w700,
                                AppColors.whiteColor),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.015),
            ],
          ),
        );
      },
    );
  }
}

class _KotVariantSelectionSheet extends StatefulWidget {
  final dynamic item;
  final List<dynamic> variants;
  final KotController controller;
  final String Function(String?) getImageUrl;

  const _KotVariantSelectionSheet({
    required this.item,
    required this.variants,
    required this.controller,
    required this.getImageUrl,
  });

  @override
  State<_KotVariantSelectionSheet> createState() =>
      _KotVariantSelectionSheetState();
}

class _KotVariantSelectionSheetState extends State<_KotVariantSelectionSheet> {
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

  void _incrementVariant(int variantId) {
    setState(() {
      variantQuantities[variantId] = (variantQuantities[variantId] ?? 0) + 1;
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
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar (only for bottom sheet on phones)
          if (!isTablet)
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
            )
          else
            const SizedBox(height: 8),
          // Header with image and name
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
                              width: 56,
                              height: 56,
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
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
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
                      text: ((widget.item.itemName ?? 'Select Variant')
                              as String)
                          .capitalizeFirst(),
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
          // Variant list
          ...widget.variants.map((variant) {
            final variantId = variant.id ?? 0;
            final variantName = variant.name ?? 'Unknown';
            final variantPrice = variant.gstInSalesRate ?? variant.price ?? 0.0;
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
                          padding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: hasQuantity
                                ? AppColors.primaryBlueColor.withOpacity(0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: AppText(
                            text: variantName,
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
                              "₹${variantPrice.toStringAsFixed(variantPrice % 1 == 0 ? 0 : 2)}",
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
                            child: Icon(
                              Icons.remove,
                              color: AppColors.primaryTextColor,
                              size: 18,
                            ),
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
                          onTap: () => _incrementVariant(variantId),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    GestureDetector(
                      onTap: () => _incrementVariant(variantId),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          SizedBox(height: 16),
          // Save to Cart button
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
                    color:
                        hasAnyQuantity ? Colors.white : Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  AppText(
                    text: "Add to Cart",
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      hasAnyQuantity ? Colors.white : Colors.grey.shade400,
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