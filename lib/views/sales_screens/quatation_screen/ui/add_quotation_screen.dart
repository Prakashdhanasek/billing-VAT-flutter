import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/widgets/quotation_tablet_cart_panel.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/menu_item_card.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/generate_quotation_screen.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AddQuotationScreen extends StatefulWidget {
  final bool isFromEdit;
  const AddQuotationScreen({super.key, this.isFromEdit = false});

  @override
  State<AddQuotationScreen> createState() => _AddQuotationScreenState();
}

class _AddQuotationScreenState extends State<AddQuotationScreen> {
  int selectedCategoryIndex = 0;
  bool _isNavigatingToGenerate = false;
  QuatationController? _quotationController;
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

      final controller = context.read<QuatationController>();
      _quotationController = controller;

      if (!widget.isFromEdit) {
        controller.clearQuotation();
      }

      final branchController = context.read<BranchController>();

      // Fetch branches first so we can filter by branch
      await branchController.getBranches(context: context);

      if (!mounted) return;

      // Set first branch as selected if available
      if (!widget.isFromEdit && branchController.branches.isNotEmpty) {
        controller.setSelectedBranch(branchController.branches.first.id);
      }

      // Now fetch categories and items filtered by the selected branch
      await controller.fetchPosCategories(context: context);

      if (!mounted) return;

      // Fetch initial items (categoryId=0 means All)
      await controller.fetchPosCategoryItems(context: context, categoryId: 0);
    });
  }

  /// Handle scroll to load more items
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _quotationController?.loadMoreCategoryItems(context: context);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _categoryScrollController.dispose();
    // Clear cart only if navigating away (not to GenerateQuotationScreen or back to edit screen)
    if (!_isNavigatingToGenerate &&
        !widget.isFromEdit &&
        _quotationController != null) {
      final controller = _quotationController!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.clearQuotation();
      });
    }
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final controller = Provider.of<QuatationController>(context, listen: false);
    final branchController = Provider.of<BranchController>(context, listen: false);
    await Future.wait([
      controller.fetchPosCategories(context: context),
      branchController.getBranches(context: context),
    ]);
    // Reload items for the currently selected category
    final categoryId = _getSelectedCategoryId(controller);
    await controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
  }

  /// Get the selected category ID based on current selection index
  int _getSelectedCategoryId(QuatationController controller) {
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

  void _showQuantityDialog(
    BuildContext context,
    Items item,
    double currentQuantity,
  ) {
    final TextEditingController quantityController = TextEditingController(
      text: currentQuantity % 1 == 0
          ? currentQuantity.toInt().toString()
          : currentQuantity.toString(),
    );
    final quotationController = Provider.of<QuatationController>(
      context,
      listen: false,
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
                keyboardType: TextInputType.numberWithOptions(decimal: true),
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
                    quotationController.setQuotationItemQuantity(
                      item.id!,
                      qty,
                    );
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
                  quotationController.setQuotationItemQuantity(
                    item.id!,
                    qty,
                  );
                  Navigator.pop(dialogContext);
                } else if (qty == 0) {
                  quotationController.removeCartItemCompletely(item.id!);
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

  /// Show variant selection dialog for items with variants
  void _showVariantSelectionDialog(
    BuildContext context,
    Items item,
    QuatationController controller,
  ) {
    final variants = item.variants;
    if (variants == null || variants.isEmpty) {
      controller.addToQuotationCart(
        itemId: item.id!,
        itemName: item.itemName ?? '',
        salesRate: (item.salesRate ?? 0.0).toDouble(),
        gstInSalesRate: (item.salesInclusive == true)
            ? (item.gstInSalesRate ?? item.salesRate ?? 0.0).toDouble()
            : (item.salesRate ?? 0.0).toDouble() * (1 + (item.tax ?? 0) / 100),
        tax: (item.tax ?? 0.0).toDouble(),
        salesInclusive: item.salesInclusive ?? false,
        imageUrl: item.imageUrl,
      );
      return;
    }

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: SizedBox(
              width: 500,
              child: _QuotationVariantSheet(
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
          return _QuotationVariantSheet(
            item: item,
            variants: variants,
            controller: controller,
            getImageUrl: _getImageUrl,
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;

    return Consumer<QuatationController>(
      builder: (context, controller, _) {
        final posCategories = controller.posCategories;
        final menuItems = controller.posCategoryItems;
        final selectedBranchId = controller.selectedBranchId;

        // Calculate total item count from "All" category or sum of all
        final totalItemCount = posCategories.isNotEmpty &&
                posCategories.first.categoryCode == "ALL"
            ? posCategories.first.itemCount ?? 0
            : posCategories.fold(0, (sum, cat) => sum + (cat.itemCount ?? 0));

        // Responsive layout - sidebar width for categories
        final isTabletLandscape = isTablet && isLandscape;
        double sidebarWidth = isTablet ? (isLandscape ? 180 : width * 0.22) : width * 0.22;
        double contentWidth = width - sidebarWidth;

        return Scaffold(
          bottomNavigationBar: isTabletLandscape ? null : _buildBottomBar(width, height, controller),
          appBar: CustomAppBar(
            title: "Add Quotation",
            centerTitle: isTabletLandscape,
            titleWidget: isTabletLandscape
                ? SizedBox(
                    height: 40,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      backgroundColor: Colors.grey.shade100,
                      hintText: 'Search products....',
                      cursorColor: AppColors.primaryBlueColor,
                      onChanged: (value) {
                        setState(() { _searchQuery = value; });
                        if (value.trim().length >= 2) {
                          controller.searchItemsApi(context: context, query: value.trim());
                        } else if (value.trim().isEmpty) {
                          final categoryId = _getSelectedCategoryId(controller);
                          controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
                        }
                      },
                      onClear: () {
                        _searchController.clear();
                        setState(() { _searchQuery = ''; });
                        final categoryId = _getSelectedCategoryId(controller);
                        controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
                      },
                    ),
                  )
                : null,
            actions: [
              // Branch Selector
              Consumer<BranchController>(
                builder: (context, branchController, _) {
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
                        value: selectedBranchId,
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
                          controller.setSelectedBranch(value);
                          // Re-fetch categories and items for the new branch
                          controller.fetchPosCategories(context: context).then((_) {
                            setState(() {
                              selectedCategoryIndex = 0;
                              _searchQuery = '';
                              _searchController.clear();
                            });
                            controller.fetchPosCategoryItems(
                              context: context,
                              categoryId: 0,
                            );
                          });
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: isTabletLandscape
              ? _buildTabletLandscapeBody(context, controller, posCategories, menuItems, width, totalItemCount)
              : Row(
            children: [
              // ── Category Section (Vertical Sidebar) ─────────────────
              Container(
                width: sidebarWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    right: BorderSide(color: Colors.grey.shade200, width: 1),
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
                    Text(
                      "Categories",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 8),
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
                        isSelected: selectedCategoryIndex == adjustedIndex,
                      );
                    }),
                  ],
                ),
              ),

              // ── Menu Items Section ──────────────────────────────
              Expanded(
                child: Container(
                  color: Colors.grey.shade50,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      // Search Field
                      SizedBox(
                        height: isTablet ? 50 : height * 0.06,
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
                            if (value.trim().length >= 2) {
                              controller.searchItemsApi(
                                context: context,
                                query: value.trim(),
                              );
                            } else if (value.trim().isEmpty) {
                              final categoryId = _getSelectedCategoryId(controller);
                              controller.fetchPosCategoryItems(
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
                            final categoryId = _getSelectedCategoryId(controller);
                            controller.fetchPosCategoryItems(
                              context: context,
                              categoryId: categoryId,
                            );
                          },
                        ),
                      ),
                      SizedBox(height: height * 0.015),

                      // Items Grid with pagination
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
                                padding: EdgeInsets.only(bottom: height * 0.02),
                                child: Column(
                                  children: [
                                    Align(
                                      alignment: Alignment.topLeft,
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.start,
                                        runAlignment: WrapAlignment.start,
                                        crossAxisAlignment: WrapCrossAlignment.start,
                                        children: List.generate(menuItems.length, (index) {
                                          final item = menuItems[index];

                                          int crossAxisCount;
                                          if (contentWidth > 900) {
                                            crossAxisCount = 7;
                                          } else if (contentWidth > 700) {
                                            crossAxisCount = 6;
                                          } else if (contentWidth > 500) {
                                            crossAxisCount = 5;
                                          } else if (contentWidth > 350) {
                                            crossAxisCount = 4;
                                          } else {
                                            crossAxisCount = 3;
                                          }

                                          double cardWidth =
                                              (contentWidth - (crossAxisCount - 1) * 8 - 24) /
                                              crossAxisCount;

                                          // Aspect ratio: shorter cards on tablet for more rows visible
                                          double cardHeight = isTablet ? cardWidth * 1.18 : cardWidth * 1.4;

                                          return SizedBox(
                                            width: cardWidth,
                                            height: cardHeight,
                                            child: MenuItemCard(
                                              imageUrl: _getImageUrl(item.imageUrl),
                                              itemName: controller
                                                  .getItemDisplayName(item).capitalizeFirst(),
                                              price: (item.salesInclusive == true)
                                                  ? (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble()
                                                  : (item.salesRate ?? 0).toDouble() * (1 + (item.tax ?? 0) / 100),
                                              quantity: controller.getQuotationItemQuantity(item.id),
                                              hasVariants: item.hasVariants ?? false,
                                              onTap: () {
                                                if (item.hasVariants == true &&
                                                    item.variants != null &&
                                                    item.variants!.isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                      context, item, controller);
                                                } else {
                                                  controller.addToQuotationCart(
                                                    itemId: item.id!,
                                                    itemName: item.itemName ?? '',
                                                    salesRate: (item.salesRate ?? 0.0).toDouble(),
                                                    gstInSalesRate: (item.salesInclusive == true)
                                                        ? (item.gstInSalesRate ?? item.salesRate ?? 0.0).toDouble()
                                                        : (item.salesRate ?? 0.0).toDouble() * (1 + (item.tax ?? 0) / 100),
                                                    tax: (item.tax ?? 0.0).toDouble(),
                                                    salesInclusive: item.salesInclusive ?? false,
                                                    imageUrl: item.imageUrl,
                                                  );
                                                }
                                              },
                                              onIncrement: () {
                                                if (item.hasVariants == true &&
                                                    item.variants != null &&
                                                    item.variants!.isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                      context, item, controller);
                                                } else {
                                                  controller.addToQuotationCart(
                                                    itemId: item.id!,
                                                    itemName: item.itemName ?? '',
                                                    salesRate: (item.salesRate ?? 0.0).toDouble(),
                                                    gstInSalesRate: (item.salesInclusive == true)
                                                        ? (item.gstInSalesRate ?? item.salesRate ?? 0.0).toDouble()
                                                        : (item.salesRate ?? 0.0).toDouble() * (1 + (item.tax ?? 0) / 100),
                                                    tax: (item.tax ?? 0.0).toDouble(),
                                                    salesInclusive: item.salesInclusive ?? false,
                                                    imageUrl: item.imageUrl,
                                                  );
                                                }
                                              },
                                              onDecrement: () {
                                                controller.removeFromQuotationCart(item.id!);
                                              },
                                              onQuantityTap:
                                                  controller.getQuotationItemQuantity(item.id) > 0
                                                      ? () => _showQuantityDialog(
                                                          context,
                                                          item,
                                                          controller.getQuotationItemQuantity(item.id),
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
                                        padding: const EdgeInsets.symmetric(vertical: 16),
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
                                    if (!controller.hasNextPage &&
                                        menuItems.isNotEmpty &&
                                        !controller.isLoadingItems)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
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
          ),
        );
      },
    );
  }

  // ── Tablet Landscape Body ──────────────────────────────────────────────

  Widget _buildTabletLandscapeBody(
    BuildContext context,
    QuatationController controller,
    List<dynamic> posCategories,
    List<dynamic> menuItems,
    double width,
    int totalItemCount,
  ) {
    const double cartPanelWidth = 360.0;
    return Row(
      children: [
        // LEFT: Horizontal category chips + GridView
        Expanded(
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
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                        if (cat.categoryCode == "ALL") return const SizedBox.shrink();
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

                // Products GridView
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
                                  crossAxisCount: (width - cartPanelWidth) > 900
                                      ? 7
                                      : (width - cartPanelWidth) > 700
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
                                              color: AppColors.primaryBlueColor),
                                        ),
                                      ),
                                    );
                                  }
                                  final item = menuItems[index];
                                  return MenuItemCard(
                                    imageUrl: _getImageUrl(item.imageUrl),
                                    itemName: controller
                                        .getItemDisplayName(item)
                                        .capitalizeFirst(),
                                    price: (item.salesInclusive == true)
                                        ? (item.gstInSalesRate ??
                                                item.salesRate ??
                                                0)
                                            .toDouble()
                                        : (item.salesRate ?? 0).toDouble() *
                                            (1 + (item.tax ?? 0) / 100),
                                    quantity: controller
                                        .getQuotationItemQuantity(item.id),
                                    hasVariants: item.hasVariants ?? false,
                                    onTap: () {
                                      if (item.hasVariants == true &&
                                          item.variants != null &&
                                          item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(
                                            context, item, controller);
                                      } else {
                                        controller.addToQuotationCart(
                                          itemId: item.id!,
                                          itemName: item.itemName ?? '',
                                          salesRate:
                                              (item.salesRate ?? 0.0).toDouble(),
                                          gstInSalesRate: (item.salesInclusive ==
                                                  true)
                                              ? (item.gstInSalesRate ??
                                                      item.salesRate ??
                                                      0.0)
                                                  .toDouble()
                                              : (item.salesRate ?? 0.0)
                                                      .toDouble() *
                                                  (1 + (item.tax ?? 0) / 100),
                                          tax: (item.tax ?? 0.0).toDouble(),
                                          salesInclusive:
                                              item.salesInclusive ?? false,
                                          imageUrl: item.imageUrl,
                                        );
                                      }
                                    },
                                    onIncrement: () {
                                      if (item.hasVariants == true &&
                                          item.variants != null &&
                                          item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(
                                            context, item, controller);
                                      } else {
                                        controller.addToQuotationCart(
                                          itemId: item.id!,
                                          itemName: item.itemName ?? '',
                                          salesRate:
                                              (item.salesRate ?? 0.0).toDouble(),
                                          gstInSalesRate: (item.salesInclusive ==
                                                  true)
                                              ? (item.gstInSalesRate ??
                                                      item.salesRate ??
                                                      0.0)
                                                  .toDouble()
                                              : (item.salesRate ?? 0.0)
                                                      .toDouble() *
                                                  (1 + (item.tax ?? 0) / 100),
                                          tax: (item.tax ?? 0.0).toDouble(),
                                          salesInclusive:
                                              item.salesInclusive ?? false,
                                          imageUrl: item.imageUrl,
                                        );
                                      }
                                    },
                                    onDecrement: () => controller
                                        .removeFromQuotationCart(item.id!),
                                    onQuantityTap: controller
                                                .getQuotationItemQuantity(
                                                    item.id) >
                                            0
                                        ? () => _showQuantityDialog(
                                              context,
                                              item,
                                              controller
                                                  .getQuotationItemQuantity(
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

        // RIGHT: Quotation Cart Panel
        SizedBox(
          width: cartPanelWidth,
          child: QuotationTabletCartPanel(
            isFromEdit: widget.isFromEdit,
            branchId: controller.selectedBranchId,
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalCategoryChip({
    required int index,
    required String name,
    required int count,
    required bool isSelected,
    required QuatationController controller,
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
          final categoryId = index == 0 ? 0 : _getSelectedCategoryId(controller);
          controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
          _scrollCategoryIntoView(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlueColor : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade300,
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
    final viewportWidth = _categoryScrollController.position.viewportDimension;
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
        // Fetch items for the selected category from API
        final controller = Provider.of<QuatationController>(
          context,
          listen: false,
        );
        final categoryId = index == 0 ? 0 : _getSelectedCategoryId(controller);
        controller.fetchPosCategoryItems(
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

  // ===== BOTTOM BAR (Same pattern as POS Sales) =====
  Widget _buildBottomBar(
      double width, double height, QuatationController controller) {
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
                text: controller.totalCartItems.toString().padLeft(2, '0'),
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
                text: controller.totalCartQuantity % 1 == 0
                    ? controller.totalCartQuantity
                        .toInt()
                        .toString()
                        .padLeft(2, '0')
                    : controller.totalCartQuantity.toStringAsFixed(2),
                style: appTextStyle(
                    15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const Spacer(),
              AppText(
                text:
                    "₹ ${controller.totalQuotationAmount.toStringAsFixed(0)}/-",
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

          // Next Button (same as POS Sales)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: () {
                    // Validate if cart has items
                    if (controller.totalCartItems == 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              const Text('Please select at least one item'),
                            ],
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    _isNavigatingToGenerate = true;
                    if (widget.isFromEdit) {
                      // When adding more items, just go back
                      Navigator.pop(context);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => GenerateQuotationScreen(
                            branchId: controller.selectedBranchId,
                          ),
                        ),
                      ).then((_) {
                        if (mounted) {
                          _isNavigatingToGenerate = false;
                        }
                      });
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: height * 0.015),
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
                        text: widget.isFromEdit ? "Done" : "Next",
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
  }
}

// ===== VARIANT SELECTION BOTTOM SHEET =====
class _QuotationVariantSheet extends StatefulWidget {
  final Items item;
  final List<ItemVariant> variants;
  final QuatationController controller;
  final String Function(String?) getImageUrl;

  const _QuotationVariantSheet({
    required this.item,
    required this.variants,
    required this.controller,
    required this.getImageUrl,
  });

  @override
  State<_QuotationVariantSheet> createState() =>
      _QuotationVariantSheetState();
}

class _QuotationVariantSheetState extends State<_QuotationVariantSheet> {
  Map<int, double> variantQuantities = {};

  @override
  void initState() {
    super.initState();
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      final cartId = (widget.item.id ?? 0) * 10000 + variantId;
      variantQuantities[variantId] =
          widget.controller.getQuotationItemQuantity(cartId);
    }
  }

  void _incrementVariant(int variantId) {
    setState(() {
      variantQuantities[variantId] = (variantQuantities[variantId] ?? 0) + 1;
    });
  }

  void _decrementVariant(int variantId) {
    setState(() {
      final current = variantQuantities[variantId] ?? 0;
      if (current > 0) {
        variantQuantities[variantId] = current - 1;
      }
    });
  }

  void _saveToCart() {
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      final newQty = variantQuantities[variantId] ?? 0;
      final cartId = (widget.item.id ?? 0) * 10000 + variantId;
      final existingQty =
          widget.controller.getQuotationItemQuantity(cartId);

      if (newQty != existingQty) {
        final salesRate = (widget.item.salesRate ?? 0.0).toDouble();
        final gstInSalesRate =
            (widget.item.gstInSalesRate ?? salesRate).toDouble();
        final taxPercent = (widget.item.tax ?? 0.0).toDouble();

        double finalRate = salesRate;
        double finalGstInSalesRate = gstInSalesRate;
        double finalTax = taxPercent;

        if (variant.saleRate != null) {
          finalRate = variant.saleRate!.toDouble();
        }
        if (variant.gstInSalesRate != null && variant.gstInSalesRate != 0) {
          finalGstInSalesRate = variant.gstInSalesRate!.toDouble();
        } else if (variant.price != null && variant.price != 0) {
          finalGstInSalesRate = variant.price!.toDouble();
        } else if (variant.multiplier != null) {
          finalGstInSalesRate =
              gstInSalesRate * variant.multiplier!.toDouble();
          finalRate = salesRate * variant.multiplier!.toDouble();
        }
        // Use variant tax if > 0, otherwise fall back to parent item tax
        if (variant.tax != null && variant.tax! > 0) {
          finalTax = variant.tax!.toDouble();
        }

        // For exclusive items, compute inclusive gstInSalesRate from base rate
        if (!(widget.item.salesInclusive ?? false) && finalRate > 0) {
          finalGstInSalesRate = finalRate * (1 + finalTax / 100);
        }

        widget.controller.setVariantQuantityInCart(
          itemId: widget.item.id!,
          variantId: variantId,
          quantity: newQty,
          itemName:
              '${widget.item.itemName ?? ''} (${variant.name ?? ''})',
          variantName: variant.name,
          rate: finalRate,
          gstInSalesRate: finalGstInSalesRate,
          tax: finalTax,
          salesInclusive: widget.item.salesInclusive ?? false,
          imageUrl: widget.item.imageUrl,
          multiplier: variant.multiplier?.toDouble(),
        );
      }
    }
    Navigator.pop(context);
  }

  bool get hasAnyQuantity =>
      variantQuantities.values.any((qty) => qty > 0);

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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text:
                          (widget.item.itemName ?? 'Select Variant')
                              .capitalizeFirst(),
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      text: "Select variant & quantity",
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
                  padding: const EdgeInsets.all(6),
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
          const SizedBox(height: 20),

          // Variant list
          ...widget.variants
              .where((v) => v.isActive != false)
              .map((variant) {
            final variantId = variant.id ?? 0;
            final variantName = variant.name ?? 'Unknown';
            final variantBaseRate = (variant.saleRate ?? variant.price ?? 0.0);
            // Use variant tax if > 0, otherwise fall back to parent item tax
            double taxPct = (variant.tax != null && variant.tax! > 0)
                ? variant.tax!
                : (widget.item.tax ?? 0);
            if (taxPct == 0 && variant.gstInSalesRate != null && variantBaseRate > 0 && variant.gstInSalesRate! > variantBaseRate) {
              taxPct = ((variant.gstInSalesRate! / variantBaseRate) - 1) * 100;
            }
            final variantPrice = (widget.item.salesInclusive == true)
                ? (variant.gstInSalesRate ?? variantBaseRate)
                : variantBaseRate * (1 + taxPct / 100);
            final quantity = variantQuantities[variantId] ?? 0;
            final hasQuantity = quantity > 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Variant info
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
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
                        const SizedBox(width: 10),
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
                  // Quantity controls or Add button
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
                            child: const Icon(
                              Icons.remove,
                              color: Colors.black87,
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
                            child: const Icon(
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
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),

          const SizedBox(height: 16),

          // Add to Quotation button
          GestureDetector(
            onTap: hasAnyQuantity ? _saveToCart : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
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
                    Icons.description_outlined,
                    color:
                        hasAnyQuantity ? Colors.white : Colors.grey.shade400,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  AppText(
                    text: "Add to Quotation",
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
