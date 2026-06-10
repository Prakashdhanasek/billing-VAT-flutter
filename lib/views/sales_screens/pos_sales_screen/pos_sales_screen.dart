import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/menu_item_card.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/generate_pos_sale.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/plans_pricing_screen.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/widgets/barcode_scanner_sheet.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/widgets/pos_tablet_cart_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class PosSalesScreen extends StatefulWidget {
  final bool isFromEdit;
  const PosSalesScreen({super.key, this.isFromEdit = false});

  @override
  State<PosSalesScreen> createState() => _PosSalesScreenState();
}

class _PosSalesScreenState extends State<PosSalesScreen> {
  int selectedCategoryIndex = 0;
  bool _isNavigatingToGenerate = false;
  PosSaleController? _posSaleController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      
      final controller = Provider.of<PosSaleController>(context, listen: false);
      _posSaleController = controller;
      
      final branchController = Provider.of<BranchController>(
        context,
        listen: false,
      );
      final generalSettingsController = Provider.of<GeneralSettingsController>(
        context,
        listen: false,
      );

      // Fetch branches and settings in parallel
      await Future.wait([
        branchController.getBranches(context: context),
        generalSettingsController.fetchGeneralSettings(context: context),
      ]);

      if (!mounted) return;

      // Set branch BEFORE fetching categories/items so they are filtered correctly
      if (widget.isFromEdit) {
        controller.setSelectedBranchIdWithoutClear(controller.branchId);
      } else if (branchController.branches.isNotEmpty) {
        controller.setSelectedBranchId(branchController.branches.first.id);
      }

      // Now fetch categories and items with the branch filter applied
      await controller.fetchPosCategories(context: context);
      if (!mounted) return;
      await controller.fetchPosCategoryItems(context: context, categoryId: 0);
      controller.fetchPriceListNames(context: context);

      // Get branch-level negativeStockEntry
      final negativeStockEntry =
          generalSettingsController.getGeneralSettings.isNotEmpty
          ? (generalSettingsController
                    .getGeneralSettings
                    .first
                    .negativeStockEntry ??
                false)
          : false;
      controller.setBranchNegativeStockEntry(negativeStockEntry);
    });
  }

  /// Handle scroll to load more items
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _posSaleController?.loadMoreCategoryItems(context: context);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _categoryScrollController.dispose();
    // Clear cart only if navigating away (not to GeneratePosSaleScreen or back to edit screen)
    if (!_isNavigatingToGenerate && !widget.isFromEdit && _posSaleController != null) {
      final controller = _posSaleController!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.resetData();
      });
    }
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final controller = Provider.of<PosSaleController>(context, listen: false);
    final branchController = Provider.of<BranchController>(context, listen: false);
    await Future.wait([
      controller.fetchPosCategories(context: context),
      branchController.getBranches(context: context),
    ]);
    // Reload items for the currently selected category
    final categoryId = _getSelectedCategoryId(controller);
    await controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
  }

  /// Handle barcode scanner submit (Enter key pressed)
  /// If exactly one item is found, auto-add to cart and clear search
  Future<void> _handleBarcodeSubmit(String value) async {
    _searchDebounce?.cancel(); // Cancel pending debounce - scanner sends full value instantly
    final query = value.trim();
    if (query.isEmpty) return;

    final controller = Provider.of<PosSaleController>(context, listen: false);
    await controller.searchItemsApi(context: context, query: query);

    if (!mounted) return;

    final results = controller.posCategoryItems;

    // Try exact barcode match first (handles case where "102" search returns both "102" and "1021")
    dynamic exactMatch;
    final exactMatches = results.where(
      (item) => item.barcode != null && item.barcode!.trim() == query,
    ).toList();
    if (exactMatches.length == 1) {
      exactMatch = exactMatches.first;
    }

    if (exactMatch != null) {
      // Exact barcode match: auto-add to cart
      if (exactMatch.hasVariants == true && exactMatch.variants != null && exactMatch.variants!.isNotEmpty) {
        _showVariantSelectionDialog(context, exactMatch, controller);
      } else {
        controller.addToCart(exactMatch, context,
            branchNegativeStockEntry: controller.branchNegativeStockEntry);
      }
      _searchController.clear();
      setState(() { _searchQuery = ''; });
      final categoryId = _getSelectedCategoryId(controller);
      controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
    } else if (results.length == 1) {
      // Single result: auto-add to cart, clear search, reload categories
      final item = results.first;
      if (item.hasVariants == true && item.variants != null && item.variants!.isNotEmpty) {
        _showVariantSelectionDialog(context, item, controller);
      } else {
        controller.addToCart(item, context,
            branchNegativeStockEntry: controller.branchNegativeStockEntry);
      }
      _searchController.clear();
      setState(() { _searchQuery = ''; });
      final categoryId = _getSelectedCategoryId(controller);
      controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
    } else if (results.length > 1) {
      // Multiple results with no exact barcode match: show for manual selection
      _searchController.clear();
      setState(() { _searchQuery = ''; });
    }

    // Re-focus search field for continuous scanning
    _searchFocusNode.requestFocus();
  }

  /// Open the camera barcode scanner sheet and handle the scanned result.
  Future<void> _openBarcodeScanner() async {
    final scanned = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BarcodeScannerSheet(),
    );
    if (!mounted || scanned == null || scanned.isEmpty) return;
    _searchController.text = scanned;
    setState(() { _searchQuery = scanned; });
    await _handleBarcodeSubmit(scanned);
  }

  /// Builds the barcode scan icon button placed beside the search field.
  Widget _buildBarcodeScanButton() {
    return GestureDetector(
      onTap: _openBarcodeScanner,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.qr_code_scanner_rounded,
            color: Colors.white, size: 22),
      ),
    );
  }

  /// Get the selected category ID based on current selection index
  int _getSelectedCategoryId(PosSaleController controller) {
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
    if (imageUrl == null || imageUrl.isEmpty) {
      return ''; // Empty string will trigger MenuItemCard to show placeholder icon
    }

    // If the URL already starts with http/https, return as is
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }

    // If it's a local file path, return as is
    if (imageUrl.startsWith('/data/') || imageUrl.startsWith('/storage/') ||
        imageUrl.contains('/cache/') || imageUrl.contains('/app_flutter/')) {
      return imageUrl;
    }

    // If it's a relative path, prepend the base URL
    if (imageUrl.startsWith('/')) {
      return '${ApiEndpoint.baseUrl}$imageUrl';
    }

    // Otherwise, add base URL with a slash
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
    final posController = Provider.of<PosSaleController>(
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
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  AppText(
                    text: 'Sale Rate : ',
                    style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  AppText(
                    text: '₹${(item.salesRate ?? 0) % 1 == 0 ? (item.salesRate ?? 0).toInt().toString() : (item.salesRate ?? 0).toStringAsFixed(2)}',
                    style: appTextStyle(12, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 14,
                    color: Colors.grey.shade300,
                  ),
                  SizedBox(width: 12),
                  AppText(
                    text: 'MRP : ',
                    style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  AppText(
                    text: '₹${(item.mrp ?? 0) % 1 == 0 ? (item.mrp ?? 0).toInt().toString() : (item.mrp ?? 0).toStringAsFixed(2)}',
                    style: appTextStyle(12, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  AppText(
                    text: 'Stock : ',
                    style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  AppText(
                    text: '${(item.stock ?? 0) % 1 == 0 ? (item.stock ?? 0).toInt().toString() : (item.stock ?? 0).toStringAsFixed(2)}',
                    style: appTextStyle(12, FontWeight.w700, (item.stock ?? 0) > 0 ? AppColors.green : Colors.red),
                  ),
                ],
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
                    posController.setItemQuantity(
                      item.id,
                      qty,
                      branchNegativeStockEntry: posController.branchNegativeStockEntry,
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
                  posController.setItemQuantity(
                    item.id,
                    qty,
                    branchNegativeStockEntry: posController.branchNegativeStockEntry,
                  );
                  Navigator.pop(dialogContext);
                } else if (qty == 0) {
                  posController.removeFromCart(item.id);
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
    dynamic item,
    PosSaleController controller,
  ) {
    final variants = item.variants as List<dynamic>?;
    if (variants == null || variants.isEmpty) {
      // No variants, add directly
      controller.addToCart(
        item,
        context,
        branchNegativeStockEntry: controller.branchNegativeStockEntry,
      );
      return;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final screenShortSide = MediaQuery.of(context).size.shortestSide;
    final isTabletDevice = screenShortSide > 600;

    if (isTabletDevice) {
      // Use a centered dialog for tablet
      showDialog(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.2,
              vertical: 40,
            ),
            child: _VariantSelectionSheet(
              item: item,
              variants: variants,
              controller: controller,
              getImageUrl: _getImageUrl,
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
          return _VariantSelectionSheet(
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

    return Consumer<PosSaleController>(
      builder: (context, controller, child) {
        final posCategories = controller.posCategories;
        final menuItems = controller.posCategoryItems;
        final selectedBranchId = controller.selectedBranchId;
        final branchNegativeStockEntry = controller.branchNegativeStockEntry;

        // Calculate total item count from "All" category or sum of all
        final totalItemCount = posCategories.isNotEmpty &&
                posCategories.first.categoryCode == "ALL"
            ? posCategories.first.itemCount ?? 0
            : posCategories.fold(0, (sum, cat) => sum + (cat.itemCount ?? 0));

        // Responsive layout - sidebar width for categories
        final shortestSide = MediaQuery.of(context).size.shortestSide;
        final isTablet = shortestSide > 600;
        double sidebarWidth = isTablet ? (width > height ? 180 : width * 0.22) : width * 0.22;
        double contentWidth = width - sidebarWidth;

        final isTabletLandscape = isTablet && width > height;

        return Scaffold(
          bottomNavigationBar: isTablet ? null : itemTotalButton(),
          appBar: CustomAppBar(
            title: "POS Sales",
            centerTitle: isTablet,
            titleWidget: isTablet
                ? SizedBox(
                    height: 40,
                    child: Row(
                      children: [
                        Expanded(
                          child: SearchFieldWidget(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                            backgroundColor: Colors.grey.shade100,
                            hintText: 'Search products....',
                            cursorColor: AppColors.primaryBlueColor,
                            onChanged: (value) {
                              _searchDebounce?.cancel();
                              setState(() { _searchQuery = value; });
                              if (value.trim().isEmpty) {
                                final categoryId = _getSelectedCategoryId(controller);
                                controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
                              } else if (value.trim().length >= 2) {
                                _searchDebounce = Timer(const Duration(milliseconds: 500), () {
                                  if (mounted) {
                                    controller.searchItemsApi(context: context, query: value.trim());
                                  }
                                });
                              }
                            },
                            onSubmitted: (value) => _handleBarcodeSubmit(value),
                            onClear: () {
                              _searchController.clear();
                              setState(() { _searchQuery = ''; });
                              final categoryId = _getSelectedCategoryId(controller);
                              controller.fetchPosCategoryItems(context: context, categoryId: categoryId);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildBarcodeScanButton(),
                      ],
                    ),
                  )
                : null,
            actions: [
              // Branch Selector
              Consumer<BranchController>(
                builder: (context, branchController, child) {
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
                        onChanged: widget.isFromEdit
                            ? null
                            : (value) {
                                controller.setSelectedBranchId(value);
                                // Re-fetch categories and items for the new branch
                                controller.fetchPosCategories(context: context);
                                setState(() {
                                  selectedCategoryIndex = 0;
                                  _searchQuery = '';
                                  _searchController.clear();
                                });
                                controller.fetchPosCategoryItems(
                                  context: context,
                                  categoryId: 0,
                                );
                                controller.fetchPriceListNames(
                                  context: context,
                                );
                              },
                      ),
                    ),
                  );
                },
              ),
              // Price List Selector
              if (controller.priceListNames.isNotEmpty)
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.currency_rupee_rounded,
                    size: 20,
                    color: controller.selectedPriceListName != 'Default'
                        ? AppColors.primaryBlueColor
                        : Colors.grey.shade700,
                  ),
                  onSelected: (value) {
                    controller.setSelectedPriceListName(value);
                    final categoryId = _getSelectedCategoryId(controller);
                    controller.fetchPosCategoryItems(
                      context: context,
                      categoryId: categoryId,
                    );
                  },
                  itemBuilder: (_) {
                    return controller.priceListNames.map((pl) {
                      final isSelected =
                          pl.priceListName == controller.selectedPriceListName;
                      return PopupMenuItem<String>(
                        value: pl.priceListName,
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              size: 18,
                              color: isSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade400,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              pl.priceListName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight:
                                    isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primaryBlueColor
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                ),
            ],
          ),
          body: isTablet
              ? _buildTabletLandscapeBody(
                  context, controller, posCategories, menuItems,
                  isTablet, width, height, contentWidth, sidebarWidth,
                  branchNegativeStockEntry, totalItemCount)
              : Row(
            children: [
              // Category Section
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
                      style: const TextStyle(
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
                        isSelected: selectedCategoryIndex == adjustedIndex,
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
                      // Search Field
                      SizedBox(
                        height: isTablet ? 50 : height * 0.06,
                        child: Row(
                          children: [
                            Expanded(
                              child: SearchFieldWidget(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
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
                                  _searchDebounce?.cancel();
                                  setState(() {
                                    _searchQuery = value;
                                  });
                                  if (value.trim().isEmpty) {
                                    final categoryId = _getSelectedCategoryId(controller);
                                    controller.fetchPosCategoryItems(
                                      context: context,
                                      categoryId: categoryId,
                                    );
                                  } else if (value.trim().length >= 2) {
                                    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
                                      if (mounted) {
                                        controller.searchItemsApi(
                                          context: context,
                                          query: value.trim(),
                                        );
                                      }
                                    });
                                  }
                                },
                                onSubmitted: (value) => _handleBarcodeSubmit(value),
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
                            const SizedBox(width: 8),
                            _buildBarcodeScanButton(),
                          ],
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
                                              quantity: controller.getItemQuantity(item.id),
                                              hasVariants: item.hasVariants ?? false,
                                              onTap: () {
                                                if (item.hasVariants == true &&
                                                    item.variants != null &&
                                                    item.variants!.isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                      context, item, controller);
                                                } else {
                                                  controller.addToCart(item, context,
                                                      branchNegativeStockEntry:
                                                          branchNegativeStockEntry);
                                                }
                                              },
                                              onIncrement: () {
                                                if (item.hasVariants == true &&
                                                    item.variants != null &&
                                                    item.variants!.isNotEmpty) {
                                                  _showVariantSelectionDialog(
                                                      context, item, controller);
                                                } else {
                                                  controller.addToCart(item, context,
                                                      branchNegativeStockEntry:
                                                          branchNegativeStockEntry);
                                                }
                                              },
                                              onDecrement: () {
                                                controller.removeFromCart(item.id);
                                              },
                                              onQuantityTap:
                                                  controller.getItemQuantity(item.id) > 0
                                                      ? () => _showQuantityDialog(
                                                          context,
                                                          item,
                                                          controller.getItemQuantity(item.id),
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
                                    if (!controller.hasNextPage &&
                                        menuItems.isNotEmpty &&
                                        !controller.isLoadingItems)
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
          ),
        );
      },
    );
  }

  /// Tablet landscape: horizontal categories + product grid (left) + cart panel (right)
  Widget _buildTabletLandscapeBody(
    BuildContext context,
    PosSaleController controller,
    List<dynamic> posCategories,
    List<dynamic> menuItems,
    bool isTablet,
    double width,
    double height,
    double contentWidth,
    double sidebarWidth,
    bool branchNegativeStockEntry,
    int totalItemCount,
  ) {
    // Product area takes ~60% (landscape) or ~55% (portrait), cart takes the rest
    final isLandscape = width > height;
    return Row(
      children: [
        // LEFT: Categories (horizontal) + Products grid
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

                // Products grid
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primaryBlueColor,
                    onRefresh: _onRefresh,
                    child: controller.isLoadingItems && menuItems.isEmpty
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlueColor))
                        : menuItems.isEmpty
                            ? Center(
                                child: AppText(
                                  text: _searchQuery.isNotEmpty
                                      ? "No items found for '$_searchQuery'"
                                      : "No items available",
                                  style: appTextStyle(16, FontWeight.w500, AppColors.hintTextColor),
                                ),
                              )
                            : GridView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: isLandscape
                                      ? (width * 0.6 > 900 ? 7 : width * 0.6 > 700 ? 6 : 5)
                                      : (width * 0.55 > 600 ? 5 : 4),
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                  childAspectRatio: isLandscape ? 0.85 : 0.82,
                                ),
                                itemCount: menuItems.length + (controller.isLoadingItems ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= menuItems.length) {
                                    return const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: SizedBox(
                                          width: 24, height: 24,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryBlueColor),
                                        ),
                                      ),
                                    );
                                  }
                                  final item = menuItems[index];
                                  return MenuItemCard(
                                    imageUrl: _getImageUrl(item.imageUrl),
                                    itemName: controller.getItemDisplayName(item).capitalizeFirst(),
                                    price: (item.salesInclusive == true)
                                        ? (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble()
                                        : (item.salesRate ?? 0).toDouble() * (1 + (item.tax ?? 0) / 100),
                                    quantity: controller.getItemQuantity(item.id),
                                    hasVariants: item.hasVariants ?? false,
                                    onTap: () {
                                      if (item.hasVariants == true && item.variants != null && item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(context, item, controller);
                                      } else {
                                        controller.addToCart(item, context, branchNegativeStockEntry: branchNegativeStockEntry);
                                      }
                                    },
                                    onIncrement: () {
                                      if (item.hasVariants == true && item.variants != null && item.variants!.isNotEmpty) {
                                        _showVariantSelectionDialog(context, item, controller);
                                      } else {
                                        controller.addToCart(item, context, branchNegativeStockEntry: branchNegativeStockEntry);
                                      }
                                    },
                                    onDecrement: () => controller.removeFromCart(item.id),
                                    onQuantityTap: controller.getItemQuantity(item.id) > 0
                                        ? () => _showQuantityDialog(context, item, controller.getItemQuantity(item.id))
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
          child: PosTabletCartPanel(
            isFromEdit: widget.isFromEdit,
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
    required PosSaleController controller,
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
          // Auto-scroll to keep selected chip visible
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
                      color: AppColors.primaryBlueColor.withValues(alpha: 0.3),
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
    // Estimate ~90px per chip (padding + text width)
    const double estimatedChipWidth = 90.0;
    final targetOffset = index * estimatedChipWidth;
    final maxOffset = _categoryScrollController.position.maxScrollExtent;
    final viewportWidth = _categoryScrollController.position.viewportDimension;
    // Center the chip in the viewport
    final scrollTo = (targetOffset - viewportWidth / 2 + estimatedChipWidth / 2)
        .clamp(0.0, maxOffset);
    _categoryScrollController.animateTo(
      scrollTo,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _navigateToCheckout(PosSaleController controller) {
    if (controller.totalItems == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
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
      Navigator.pop(context);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GeneratePosSaleScreen(
            branchId: controller.selectedBranchId,
          ),
        ),
      ).then((_) {
        if (mounted) {
          _isNavigatingToGenerate = false;
        }
      });
    }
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
        final controller = Provider.of<PosSaleController>(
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

  //bottom nav bar
  Widget itemTotalButton() {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Consumer<PosSaleController>(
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
                      15,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: controller.totalItems.toString().padLeft(2, '0'),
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
                    text: controller.totalQuantity % 1 == 0
                        ? controller.totalQuantity.toInt().toString().padLeft(2, '0')
                        : controller.totalQuantity.toStringAsFixed(2),
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  AppText(
                    text: "₹ ${controller.totalAmount.toStringAsFixed(0)}/-",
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

              // Hold & Proceed Buttons
              Row(
                children: [
                  // Proceed Button
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: () async {
                        // Validate if cart has items
                        if (controller.totalItems == 0) {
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

                        // Check branch-level subscription before proceeding (skip on iOS)
                        if (!Platform.isIOS) {
                          final planController = Provider.of<PlanController>(context, listen: false);
                          final subscriptionResult = await planController.checkSubscription(context: context);

                          if (subscriptionResult != null && subscriptionResult.branchSubscriptions != null) {
                            final branchSub = subscriptionResult.branchSubscriptions!.firstWhere(
                              (b) => b.branchId == controller.selectedBranchId,
                              orElse: () => subscriptionResult.branchSubscriptions!.first,
                            );

                            if (branchSub.hasActiveSubscription != true) {
                              if (!mounted) return;
                              _showBranchSubscriptionDialog(branchSub.branchName ?? 'this branch');
                              return;
                            }
                          }
                        }

                        _isNavigatingToGenerate = true;
                        if (widget.isFromEdit) {
                          // When adding more items for edit, just go back to edit screen
                          Navigator.pop(context);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GeneratePosSaleScreen(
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

/// Stateful widget for variant selection with quantity controls
class _VariantSelectionSheet extends StatefulWidget {
  final dynamic item;
  final List<dynamic> variants;
  final PosSaleController controller;
  final String Function(String?) getImageUrl;

  const _VariantSelectionSheet({
    required this.item,
    required this.variants,
    required this.controller,
    required this.getImageUrl,
  });

  @override
  State<_VariantSelectionSheet> createState() => _VariantSelectionSheetState();
}

class _VariantSelectionSheetState extends State<_VariantSelectionSheet> {
  // Track quantities for each variant by variant id
  Map<int, double> variantQuantities = {};
  // Track error message for stock
  String? _stockErrorMessage;

  @override
  void initState() {
    super.initState();
    // Initialize quantities from cart
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      // Create unique cart ID same as controller logic
      final cartItemId = widget.item.id * 10000 + variantId;
      final existingQty = widget.controller.getItemQuantity(cartItemId);
      variantQuantities[variantId] = existingQty;
    }
  }

  void _incrementVariant(int variantId, dynamic variant) {
    final currentQty = variantQuantities[variantId] ?? 0;
    final allowNegativeStock = (widget.item.negativeStockEntry ?? false) || 
        widget.controller.branchNegativeStockEntry;

    // Check if this is a Qty variant (variantType == 1) - shared stock from parent
    final isQtyVariant = widget.item.variantType == 1;
    
    double availableQtyForThisVariant;
    String stockDisplayText;
    
    if (isQtyVariant) {
      // For Qty variants: stock is shared from parent item
      // Calculate how much parent stock is already committed by all selected variants
      final parentStock = (widget.item.stock ?? 0.0) as double;
      double committedStock = 0.0;
      
      for (var v in widget.variants) {
        final vId = v.id ?? 0;
        final vQty = variantQuantities[vId] ?? 0;
        final vMultiplier = (v.multiplier ?? 1.0) as double;
        committedStock += vQty * vMultiplier;
      }
      
      final remainingParentStock = parentStock - committedStock;
      final variantMultiplier = (variant.multiplier ?? 1.0) as double;
      
      // Calculate how many more of this variant can be added
      // Need at least (multiplier) kg to add 1 qty
      availableQtyForThisVariant = currentQty + (remainingParentStock / variantMultiplier).floor();
      stockDisplayText = '${remainingParentStock.toStringAsFixed(1)}kg remaining (need ${variantMultiplier.toStringAsFixed(0)}kg per unit)';
    } else {
      // For Feature variants (variantType == 2): each variant has its own stock
      availableQtyForThisVariant = (variant.stock ?? 0.0) as double;
      stockDisplayText = 'Available: ${availableQtyForThisVariant.toStringAsFixed(0)}';
    }

    // Check stock if negative stock is not allowed
    if (!allowNegativeStock && currentQty >= availableQtyForThisVariant) {
      setState(() {
        _stockErrorMessage = 'Insufficient stock for ${variant.name}! $stockDisplayText';
      });
      // Auto clear after 2 seconds
      Future.delayed(Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _stockErrorMessage = null;
          });
        }
      });
      return;
    }

    setState(() {
      _stockErrorMessage = null;
      variantQuantities[variantId] = currentQty + 1;
    });
  }

  void _decrementVariant(int variantId) {
    setState(() {
      final currentQty = variantQuantities[variantId] ?? 0;
      if (currentQty > 0) {
        variantQuantities[variantId] = currentQty - 1;
      }
      _stockErrorMessage = null;
    });
  }

  void _saveToCart() {
    int addedCount = 0;
    
    for (var variant in widget.variants) {
      final variantId = variant.id ?? 0;
      final newQty = variantQuantities[variantId] ?? 0;
      final cartItemId = widget.item.id * 10000 + variantId;
      final existingQty = widget.controller.getItemQuantity(cartItemId);

      if (newQty != existingQty) {
        if (newQty > 0) {
          // Set the quantity directly
          widget.controller.setVariantItemQuantity(
            widget.item,
            variant,
            newQty,
            context,
            branchNegativeStockEntry: widget.controller.branchNegativeStockEntry,
          );
          addedCount++;
        } else if (existingQty > 0) {
          // Remove from cart
          widget.controller.removeFromCart(cartItemId);
        }
      }
    }
    
    // Show success message
    if (addedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$addedCount variant${addedCount > 1 ? 's' : ''} added to cart successfully!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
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

    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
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
          // Header with image and name
          Row(
            children: [
              // Item image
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
              SizedBox(width: 12),              // Item name
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: ((widget.item.itemName ?? 'Select Variant') as String).capitalizeFirst(),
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
              // Close button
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
          // Stock error message (inline)
          if (_stockErrorMessage != null)
            Container(
              margin: EdgeInsets.only(bottom: 12),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange.shade700,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: AppText(
                      text: _stockErrorMessage!,
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Variant list
          ...widget.variants.map((variant) {
            final variantId = variant.id ?? 0;
            final variantName = variant.name ?? 'Unknown';
            final variantBaseRate = (variant.saleRate ?? variant.price ?? 0.0);
            // Determine tax rate: prefer variant tax if > 0, then item tax
            // variant.tax may be 0.0 (not null) when API sends 0 for parent-inherited tax
            double taxPercent = (variant.tax != null && variant.tax > 0)
                ? variant.tax
                : (widget.item.tax ?? 0);
            if (taxPercent == 0 && variant.gstInSalesRate != null && variantBaseRate > 0 && variant.gstInSalesRate > variantBaseRate) {
              taxPercent = ((variant.gstInSalesRate / variantBaseRate) - 1) * 100;
            }
            final variantPrice = (widget.item.salesInclusive == true)
                ? (variant.gstInSalesRate ?? variantBaseRate)
                : variantBaseRate * (1 + taxPercent / 100);
            log('VARIANT_DEBUG: ${widget.item.itemName} | variant=${variant.name} | saleRate=${variant.saleRate} | price=${variant.price} | variant.tax=${variant.tax} | item.tax=${widget.item.tax} | salesInclusive=${widget.item.salesInclusive} | gstInSalesRate=${variant.gstInSalesRate} | taxPercent=$taxPercent | variantPrice=$variantPrice');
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
                  // Variant info
                  Expanded(
                    child: Row(
                      children: [
                        // Variant name chip
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                        // Price
                        AppText(
                          text: "₹${variantPrice.toStringAsFixed(variantPrice % 1 == 0 ? 0 : 2)}",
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
                        // Minus button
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
                        // Quantity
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
                        // Plus button
                        GestureDetector(
                          onTap: () => _incrementVariant(variantId, variant),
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
                      onTap: () => _incrementVariant(variantId, variant),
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
                    color: hasAnyQuantity ? Colors.white : Colors.grey.shade400,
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
