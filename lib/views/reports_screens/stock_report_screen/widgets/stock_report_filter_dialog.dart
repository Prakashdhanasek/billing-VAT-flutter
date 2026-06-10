import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/controller/stock_report_controller.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class _ProductSuggestionEntry {
  final int productId;
  final String itemName;
  final String? variantName;
  final String? itemCode;

  _ProductSuggestionEntry({
    required this.productId,
    required this.itemName,
    this.variantName,
    this.itemCode,
  });

  String get displayName => (variantName != null && variantName!.isNotEmpty)
      ? '$itemName - $variantName'
      : itemName;
}

class StockFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final int? initialBranchId;
  final int? initialCategoryId;
  final String? initialCategoryName;
  final int? initialManufacturerId;
  final String? initialManufacturerName;
  final int? initialProductId;
  final String? initialProductName;
  final bool initialIncludeZeroStock;
  final String initialQuickOption;
  final bool isInitial;
  final String? reportType;

  const StockFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.initialBranchId,
    this.initialCategoryId,
    this.initialCategoryName,
    this.initialManufacturerId,
    this.initialManufacturerName,
    this.initialProductId,
    this.initialProductName,
    this.initialIncludeZeroStock = false,
    this.initialQuickOption = '',
    this.isInitial = false,
    this.reportType,
  });

  @override
  State<StockFilterDialog> createState() => _StockFilterDialogState();
}

class _StockFilterDialogState extends State<StockFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _selectedBranchId;
  int? _selectedCategoryId;
  String? _selectedCategoryName;
  int? _selectedManufacturerId;
  String? _selectedManufacturerName;
  int? _selectedProductId;
  String? _selectedProductName;
  bool _includeZeroStock = false;
  String _selectedQuickOption = '';

  final TextEditingController _categorySearchController =
      TextEditingController();
  final TextEditingController _manufacturerSearchController =
      TextEditingController();
  final TextEditingController _productSearchController =
      TextEditingController();
  final FocusNode _categoryFocusNode = FocusNode();
  final FocusNode _manufacturerFocusNode = FocusNode();
  final FocusNode _productFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _categoryFieldKey = GlobalKey();
  final GlobalKey _manufacturerFieldKey = GlobalKey();
  final GlobalKey _productFieldKey = GlobalKey();
  List<PosCategory> _categorySuggestions = [];
  List<GetAllManufacture> _manufacturerSuggestions = [];
  List<_ProductSuggestionEntry> _productSuggestions = [];
  bool _showCategorySuggestions = false;
  bool _showManufacturerSuggestions = false;
  bool _showProductSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedBranchId = widget.initialBranchId;
    _selectedCategoryId = widget.initialCategoryId;
    _selectedCategoryName = widget.initialCategoryName;
    _selectedManufacturerId = widget.initialManufacturerId;
    _selectedManufacturerName = widget.initialManufacturerName;
    _selectedProductId = widget.initialProductId;
    _selectedProductName = widget.initialProductName;
    _includeZeroStock = widget.initialIncludeZeroStock;
    _selectedQuickOption = widget.initialQuickOption;

    if (_selectedCategoryName != null) {
      _categorySearchController.text = _selectedCategoryName!;
    }
    if (_selectedManufacturerName != null) {
      _manufacturerSearchController.text = _selectedManufacturerName!;
    }
    if (_selectedProductName != null) {
      _productSearchController.text = _selectedProductName!;
    }

    // Set default to today if initial
    if (widget.isInitial && _toDate == null) {
      _selectQuickOption('Today');
    }

    // Fetch branches, categories, manufacturers, and items
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
      final stockController = context.read<StockReportController>();
      if (stockController.posCategories.isEmpty) {
        stockController.fetchPosCategories();
      }
      final manufactureController = context.read<ManufactureController>();
      if (manufactureController.getAllManufacture.isEmpty) {
        manufactureController.fetchAllManufacturer(context: context);
      }
    });

    _categoryFocusNode.addListener(() {
      if (_categoryFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_categoryFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showCategorySuggestions = false;
            });
          }
        });
      }
    });

    _manufacturerFocusNode.addListener(() {
      if (_manufacturerFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_manufacturerFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showManufacturerSuggestions = false;
            });
          }
        });
      }
    });

    _productFocusNode.addListener(() {
      if (_productFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_productFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showProductSuggestions = false;
            });
          }
        });
      }
    });
  }

  void _scrollToField(GlobalKey key) {
    if (key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  }

  Future<void> _loadBranches() async {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    // Select first branch if not already selected
    if (_selectedBranchId == null && branchController.branches.isNotEmpty) {
      setState(() {
        _selectedBranchId = branchController.branches.first.id;
      });
    }
  }

  @override
  void dispose() {
    _categorySearchController.dispose();
    _manufacturerSearchController.dispose();
    _productSearchController.dispose();
    _categoryFocusNode.dispose();
    _manufacturerFocusNode.dispose();
    _productFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _selectQuickOption(String option) {
    final now = DateTime.now();
    setState(() {
      _selectedQuickOption = option;
      switch (option) {
        case 'Today':
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Week':
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Month':
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
      }
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedQuickOption = '';
        _toDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }

  Future<void> _selectFromDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _fromDate ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedQuickOption = '';
        _fromDate = DateTime(picked.year, picked.month, picked.day, 0, 0, 0);
      });
    }
  }

  void _searchCategory(String query) {
    if (query.isEmpty) {
      setState(() {
        _categorySuggestions = [];
        _showCategorySuggestions = false;
      });
      return;
    }

    final stockController = context.read<StockReportController>();
    final categories = stockController.posCategories;

    setState(() {
      _categorySuggestions = categories
          .where(
            (category) => (category.categoryName ?? '').toLowerCase().contains(
              query.toLowerCase(),
            ),
          )
          .where((category) => (category.categoryName ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showCategorySuggestions = _categorySuggestions.isNotEmpty;
    });

    if (_showCategorySuggestions) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_categoryFieldKey);
      });
    }
  }

  void _searchManufacturer(String query) {
    if (query.isEmpty) {
      setState(() {
        _manufacturerSuggestions = [];
        _showManufacturerSuggestions = false;
      });
      return;
    }

    final manufactureController = context.read<ManufactureController>();
    final manufacturers = manufactureController.getAllManufacture;

    setState(() {
      _manufacturerSuggestions = manufacturers
          .where(
            (manufacturer) => (manufacturer.name ?? '').toLowerCase().contains(
              query.toLowerCase(),
            ),
          )
          .where((manufacturer) => (manufacturer.name ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showManufacturerSuggestions = _manufacturerSuggestions.isNotEmpty;
    });

    if (_showManufacturerSuggestions) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_manufacturerFieldKey);
      });
    }
  }

  void _searchProduct(String query) {
    if (query.isEmpty) {
      setState(() {
        _productSuggestions = [];
        _showProductSuggestions = false;
      });
      return;
    }

    final stockController = context.read<StockReportController>();
    stockController.searchProducts(
      query: query,
      branchId: _selectedBranchId,
    ).then((_) {
      if (!mounted) return;
      final products = stockController.searchedProducts;

      final List<_ProductSuggestionEntry> entries = [];

      for (final product in products) {
        if ((product.itemName ?? '').isEmpty) continue;

        if (product.hasVariants == true &&
            product.variants != null &&
            product.variants!.isNotEmpty) {
          for (final variant in product.variants!) {
            entries.add(_ProductSuggestionEntry(
              productId: product.id ?? 0,
              itemName: product.itemName ?? '',
              variantName: variant.name,
              itemCode: product.itemCode,
            ));
          }
        } else {
          entries.add(_ProductSuggestionEntry(
            productId: product.id ?? 0,
            itemName: product.itemName ?? '',
            itemCode: product.itemCode,
          ));
        }

        if (entries.length >= 10) break;
      }

      setState(() {
        _productSuggestions = entries.take(10).toList();
        _showProductSuggestions = _productSuggestions.isNotEmpty;
      });

      if (_showProductSuggestions) {
        Future.delayed(const Duration(milliseconds: 100), () {
          _scrollToField(_productFieldKey);
        });
      }
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select Date';
    return DateFormat('dd MMM yyyy').format(date);
  }

  void _clearAllFilters() {
    setState(() {
      _fromDate = null;
      _toDate = DateTime.now();
      _selectedBranchId = null;
      _selectedCategoryId = null;
      _selectedCategoryName = null;
      _selectedManufacturerId = null;
      _selectedManufacturerName = null;
      _selectedProductId = null;
      _selectedProductName = null;
      _includeZeroStock = false;
      _selectedQuickOption = 'Today';
      _categorySearchController.clear();
      _manufacturerSearchController.clear();
      _productSearchController.clear();
      _categorySuggestions = [];
      _manufacturerSuggestions = [];
      _productSuggestions = [];
      _showCategorySuggestions = false;
      _showManufacturerSuggestions = false;
      _showProductSuggestions = false;
    });
    // Reload branches and select first one
    _loadBranches();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final height = size.height;
    final bool isTablet = size.shortestSide >= 600;
    final bool isLandscape = width > height;
    final double hPad = isTablet ? 28.0 : width * 0.05;

    final content = Material(
      color: Colors.transparent,
      child: Container(
        width: isTablet ? null : width,
        constraints: BoxConstraints(
          maxHeight: isTablet
              ? (isLandscape ? height * 0.90 : height * 0.88)
              : height * 0.95,
        ),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: isTablet
              ? BorderRadius.circular(20)
              : BorderRadius.vertical(top: Radius.circular(width * 0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: isTablet ? 30 : 20,
              offset: isTablet ? const Offset(0, 8) : const Offset(0, -5),
              spreadRadius: 0,
            ),
          ],
        ),
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Padding(
            padding: EdgeInsets.only(
              left: hPad,
              right: hPad,
              top: height * 0.02,
              bottom: height * 0.02,
            ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Filter Report',
                        style: appTextStyle(
                          18,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: AppColors.mediumGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.02),

                  // Quick Date Options
                  AppText(
                    text: 'Quick Selection',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  Row(
                    children: [
                      _buildQuickOptionChip('Today'),
                      if (widget.reportType != 'Negative Stock') ...
                        [
                          SizedBox(width: width * 0.025),
                          _buildQuickOptionChip('This Week'),
                          SizedBox(width: width * 0.025),
                          _buildQuickOptionChip('This Month'),
                        ],
                    ],
                  ),
                  SizedBox(height: height * 0.025),

                  // Date Range for Stock History, single date for others
                  if (widget.reportType == 'Stock History') ...[
                    // From Date
                    AppText(
                      text: 'From Date',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildDateField(
                      label: 'From Date',
                      date: _fromDate,
                      onTap: () => _selectFromDate(context),
                    ),
                    SizedBox(height: height * 0.02),
                    // To Date
                    AppText(
                      text: 'To Date',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildDateField(
                      label: 'To Date',
                      date: _toDate,
                      onTap: () => _selectDate(context),
                    ),
                  ] else ...[
                    // As of Date (single date for Closing Stock and Stock Manufacture)
                    AppText(
                      text: 'As of Date',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildDateField(
                      label: 'Date',
                      date: _toDate,
                      onTap: () => _selectDate(context),
                    ),
                  ],
                  SizedBox(height: height * 0.02),

                  // Branch Selection
                  AppText(
                    text: 'Branch',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  _buildBranchDropdown(),
                  SizedBox(height: height * 0.02),

                  // Category Search - For Closing Stock and Stock Category
                  if (widget.reportType == 'Closing Stock' ||
                      widget.reportType == 'Stock Category') ...[
                    AppText(
                      text: 'Category (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildCategorySearchField(),
                    SizedBox(height: height * 0.02),
                  ],

                  // Manufacturer Search - Only for Closing Stock and Stock Manufacture
                  if (widget.reportType == 'Closing Stock' ||
                      widget.reportType == 'Stock Manufacture') ...[
                    AppText(
                      text: 'Manufacturer (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildManufacturerSearchField(),
                    SizedBox(height: height * 0.02),
                  ],

                  // Product Search - Required for Stock History, Optional for Closing Stock
                  if (widget.reportType == 'Stock History') ...[
                    AppText(
                      text: 'Product (Required)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildProductSearchField(),
                    SizedBox(height: height * 0.02),
                  ] else if (widget.reportType == 'Closing Stock') ...[
                    AppText(
                      text: 'Product (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildProductSearchField(),
                    SizedBox(height: height * 0.02),
                  ],

                  // Include Zero Stock Toggle - Not for Stock History or Negative Stock
                  if (widget.reportType != 'Stock History' && widget.reportType != 'Negative Stock') ...[
                    _buildIncludeZeroStockToggle(),
                    SizedBox(height: height * 0.025),
                  ],

                  // Buttons
                  _buildButtons(width),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      );
   
    if (isTablet) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isLandscape ? 80.0 : 60.0,
          vertical: isLandscape ? 20.0 : 40.0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isLandscape ? 720.0 : 600.0,
          ),
          child: content,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: content,
    );
  }

  Widget _buildQuickOptionChip(String label) {
    final isSelected = _selectedQuickOption == label;
    return GestureDetector(
      onTap: () => _selectQuickOption(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor
              : AppColors.primaryBlueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: AppText(
          text: label,
          style: appTextStyle(
            12,
            FontWeight.w600,
            isSelected ? Colors.white : AppColors.primaryBlueColor,
          ),
        ),
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: label,
                    style: appTextStyle(
                      10,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AppText(
                    text: _formatDate(date),
                    style: appTextStyle(
                      13,
                      FontWeight.w600,
                      date != null
                          ? AppColors.primaryTextColor
                          : AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.mediumGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchDropdown() {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedBranchId,
              isExpanded: true,
              hint: AppText(
                text: branchController.isLoading
                    ? 'Loading branches...'
                    : 'Select Branch',
                style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.mediumGrey,
              ),
              dropdownColor: AppColors.whiteColor,
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              items: branches.map((branch) {
                return DropdownMenuItem<int>(
                  value: branch.id,
                  child: AppText(
                    text: branch.branchName ?? 'Unknown',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (int? value) {
                setState(() {
                  _selectedBranchId = value;
                });
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategorySearchField() {
    return Column(
      key: _categoryFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _categorySearchController,
            focusNode: _categoryFocusNode,
            onChanged: (value) {
              _searchCategory(value);
              if (value.isEmpty) {
                _selectedCategoryName = null;
                _selectedCategoryId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search category by name',
              hintStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.mediumGrey,
                size: 20,
              ),
              suffixIcon: _categorySearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _categorySearchController.clear();
                          _selectedCategoryName = null;
                          _selectedCategoryId = null;
                          _categorySuggestions = [];
                          _showCategorySuggestions = false;
                        });
                      },
                      child: Icon(
                        Icons.clear,
                        color: AppColors.mediumGrey,
                        size: 20,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        ),
        if (_showCategorySuggestions && _categorySuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 150),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: _categorySuggestions.length,
              itemBuilder: (context, index) {
                final category = _categorySuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedCategoryName = category.categoryName;
                      _selectedCategoryId = category.id;
                      _categorySearchController.text =
                          category.categoryName ?? '';
                      _showCategorySuggestions = false;
                      _categorySuggestions = [];
                    });
                    _categoryFocusNode.unfocus();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: index < _categorySuggestions.length - 1
                              ? Colors.grey[200]!
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.category_outlined,
                            size: 14,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppText(
                            text: category.categoryName ?? '',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildManufacturerSearchField() {
    return Column(
      key: _manufacturerFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _manufacturerSearchController,
            focusNode: _manufacturerFocusNode,
            onChanged: (value) {
              _searchManufacturer(value);
              if (value.isEmpty) {
                _selectedManufacturerName = null;
                _selectedManufacturerId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search manufacturer by name',
              hintStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.mediumGrey,
                size: 20,
              ),
              suffixIcon: _manufacturerSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _manufacturerSearchController.clear();
                          _selectedManufacturerName = null;
                          _selectedManufacturerId = null;
                          _manufacturerSuggestions = [];
                          _showManufacturerSuggestions = false;
                        });
                      },
                      child: Icon(
                        Icons.clear,
                        color: AppColors.mediumGrey,
                        size: 20,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        ),
        if (_showManufacturerSuggestions && _manufacturerSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 150),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: _manufacturerSuggestions.length,
              itemBuilder: (context, index) {
                final manufacturer = _manufacturerSuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedManufacturerName = manufacturer.name;
                      _selectedManufacturerId = manufacturer.id;
                      _manufacturerSearchController.text =
                          manufacturer.name ?? '';
                      _showManufacturerSuggestions = false;
                      _manufacturerSuggestions = [];
                    });
                    _manufacturerFocusNode.unfocus();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: index < _manufacturerSuggestions.length - 1
                              ? Colors.grey[200]!
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.factory_outlined,
                            size: 14,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppText(
                            text: manufacturer.name ?? '',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildProductSearchField() {
    return Column(
      key: _productFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _productSearchController,
            focusNode: _productFocusNode,
            onChanged: (value) {
              _searchProduct(value);
              if (value.isEmpty) {
                _selectedProductName = null;
                _selectedProductId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search product by name or code',
              hintStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.mediumGrey,
                size: 20,
              ),
              suffixIcon: _productSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _productSearchController.clear();
                          _selectedProductName = null;
                          _selectedProductId = null;
                          _productSuggestions = [];
                          _showProductSuggestions = false;
                        });
                      },
                      child: Icon(
                        Icons.clear,
                        color: AppColors.mediumGrey,
                        size: 20,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        ),
        if (_showProductSuggestions && _productSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 150),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: _productSuggestions.length,
              itemBuilder: (context, index) {
                final entry = _productSuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedProductName = entry.displayName;
                      _selectedProductId = entry.productId;
                      _productSearchController.text = entry.displayName;
                      _showProductSuggestions = false;
                      _productSuggestions = [];
                    });
                    _productFocusNode.unfocus();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: index < _productSuggestions.length - 1
                              ? Colors.grey[200]!
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            size: 14,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: entry.itemName,
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              if (entry.variantName != null &&
                                  entry.variantName!.isNotEmpty)
                                AppText(
                                  text: entry.variantName!,
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w600,
                                    AppColors.primaryBlueColor,
                                  ),
                                )
                              else if (entry.itemCode != null &&
                                  entry.itemCode!.isNotEmpty)
                                AppText(
                                  text: entry.itemCode!,
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w400,
                                    AppColors.mediumGrey,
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
      ],
    );
  }

  Widget _buildIncludeZeroStockToggle() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _includeZeroStock = !_includeZeroStock;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: _includeZeroStock
                    ? AppColors.primaryBlueColor
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: _includeZeroStock
                      ? AppColors.primaryBlueColor
                      : AppColors.mediumGrey,
                  width: 1.5,
                ),
              ),
              child: _includeZeroStock
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppText(
                text: 'Include Zero Stock Items',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButtons(double width) {
    // For Stock History, product is required
    final bool isStockHistory = widget.reportType == 'Stock History';
    final bool canApply = isStockHistory
        ? _selectedProductId != null
        : _toDate != null;

    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                _clearAllFilters();
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: AppColors.redColor, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: AppText(
                text: 'Reset',
                style: appTextStyle(14, FontWeight.w600, AppColors.redColor),
              ),
            ),
          ),
          SizedBox(width: width * 0.04),
          Expanded(
            child: ElevatedButton(
              onPressed: canApply
                  ? () {
                      Navigator.pop(context, {
                        'fromDate': _fromDate,
                        'toDate': _toDate,
                        'branchId': _selectedBranchId,
                        'categoryId': _selectedCategoryId,
                        'categoryName': _selectedCategoryName,
                        'manufacturerId': _selectedManufacturerId,
                        'manufacturerName': _selectedManufacturerName,
                        'productId': _selectedProductId,
                        'productName': _selectedProductName,
                        'includeZeroStock': _includeZeroStock,
                        'quickOption': _selectedQuickOption,
                      });
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                disabledBackgroundColor: AppColors.primaryBlueColor.withOpacity(
                  0.5,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: AppText(
                text: 'Apply Filter',
                style: appTextStyle(
                  14,
                  FontWeight.w600,
                  canApply ? Colors.white : Colors.white.withOpacity(0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
