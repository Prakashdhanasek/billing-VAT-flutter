import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_vender_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/controller/purchase_report_controller.dart';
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

class PurchaseReportFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final String? initialVendorName;
  final int? initialVendorId;
  final int? initialBranchId;
  final String? initialItemName;
  final int? initialItemId;
  final String? initialCategoryName;
  final int? initialCategoryId;
  final String? initialManufacturerName;
  final int? initialManufacturerId;
  final bool isInitial;
  final bool showItemFilter;
  final bool showCategoryFilter;
  final bool showManufacturerFilter;

  const PurchaseReportFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.initialVendorName,
    this.initialVendorId,
    this.initialBranchId,
    this.initialItemName,
    this.initialItemId,
    this.initialCategoryName,
    this.initialCategoryId,
    this.initialManufacturerName,
    this.initialManufacturerId,
    this.isInitial = false,
    this.showItemFilter = false,
    this.showCategoryFilter = false,
    this.showManufacturerFilter = false,
  });

  @override
  State<PurchaseReportFilterDialog> createState() =>
      _PurchaseReportFilterDialogState();
}

class _PurchaseReportFilterDialogState
    extends State<PurchaseReportFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedVendorName;
  int? _selectedVendorId;
  int? _selectedBranchId;
  String? _selectedItemName;
  int? _selectedItemId;
  String? _selectedCategoryName;
  int? _selectedCategoryId;
  String? _selectedManufacturerName;
  int? _selectedManufacturerId;
  String _selectedQuickOption = '';

  final ScrollController _scrollController = ScrollController();

  // Item search state
  final TextEditingController _itemSearchController = TextEditingController();
  final FocusNode _itemFocusNode = FocusNode();
  final GlobalKey _itemFieldKey = GlobalKey();
  List<_ProductSuggestionEntry> _itemSuggestions = [];
  bool _showItemSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedVendorName = widget.initialVendorName;
    _selectedVendorId = widget.initialVendorId;
    _selectedBranchId = widget.initialBranchId;
    _selectedItemName = widget.initialItemName;
    _selectedItemId = widget.initialItemId;
    _selectedCategoryName = widget.initialCategoryName;
    _selectedCategoryId = widget.initialCategoryId;
    _selectedManufacturerName = widget.initialManufacturerName;
    _selectedManufacturerId = widget.initialManufacturerId;

    // Set item search text if item name exists
    if (_selectedItemName != null) {
      _itemSearchController.text = _selectedItemName!;
    }

    // Focus node listener for item search
    _itemFocusNode.addListener(() {
      if (_itemFocusNode.hasFocus) {
        _scrollToField(_itemFieldKey);
      } else {
        if (mounted) {
          setState(() {
            _showItemSuggestions = false;
          });
        }
      }
    });

    // Detect if initial dates match a quick option
    if (_fromDate != null && _toDate != null) {
      _selectedQuickOption = _detectQuickOption(_fromDate!, _toDate!);
    }

    // Set default to today if initial
    if (widget.isInitial && _fromDate == null && _toDate == null) {
      _selectQuickOption('Today');
    }

    // Fetch branches, vendors, and categories
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
      final vendorController = context.read<VenderController>();
      if (vendorController.allVendors.isEmpty) {
        vendorController.getVendors(context: context);
      }
      // Fetch categories if category filter is shown
      if (widget.showCategoryFilter) {
        final reportController = context.read<PurchaseReportController>();
        if (reportController.posCategories.isEmpty) {
          reportController.fetchPosCategories();
        }
      }
      // Fetch manufacturers if manufacturer filter is shown
      if (widget.showManufacturerFilter) {
        final manufacturerController = context.read<ManufactureController>();
        if (manufacturerController.getAllManufacture.isEmpty) {
          manufacturerController.fetchAllManufacturer(context: context);
        }
      }
    });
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

  void _scrollToField(GlobalKey key) {
    final keyContext = key.currentContext;
    if (keyContext != null) {
      Future.delayed(const Duration(milliseconds: 100), () {
        Scrollable.ensureVisible(
          keyContext,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.3,
        );
      });
    }
  }

  void _searchProduct(String query) {
    if (query.isEmpty) {
      setState(() {
        _itemSuggestions = [];
        _showItemSuggestions = false;
      });
      return;
    }

    final reportController = context.read<PurchaseReportController>();
    reportController.searchProducts(
      query: query,
      branchId: _selectedBranchId,
    ).then((_) {
      if (!mounted) return;
      final products = reportController.searchedProducts;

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
        _itemSuggestions = entries.take(10).toList();
        _showItemSuggestions = _itemSuggestions.isNotEmpty;
      });

      if (_showItemSuggestions) {
        Future.delayed(const Duration(milliseconds: 100), () {
          _scrollToField(_itemFieldKey);
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _itemSearchController.dispose();
    _itemFocusNode.dispose();
    super.dispose();
  }

  void _selectQuickOption(String option) {
    final now = DateTime.now();
    setState(() {
      _selectedQuickOption = option;
      switch (option) {
        case 'Today':
          _fromDate = DateTime(now.year, now.month, now.day);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Week':
          // Get Monday of current week
          final monday = now.subtract(Duration(days: now.weekday - 1));
          _fromDate = DateTime(monday.year, monday.month, monday.day);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Month':
          _fromDate = DateTime(now.year, now.month, 1);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
      }
    });
  }

  String _detectQuickOption(DateTime from, DateTime to) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(monday.year, monday.month, monday.day);
    final monthStart = DateTime(now.year, now.month, 1);

    if (_isSameDay(from, todayStart) && _isSameDay(to, todayEnd)) {
      return 'Today';
    }
    if (_isSameDay(from, weekStart) && _isSameDay(to, todayEnd)) {
      return 'This Week';
    }
    if (_isSameDay(from, monthStart) && _isSameDay(to, todayEnd)) {
      return 'This Month';
    }
    return '';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isFromDate
          ? (_fromDate ?? DateTime.now())
          : (_toDate ?? DateTime.now()),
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
        _selectedQuickOption =
            ''; // Clear quick option when manually selecting date
        if (isFromDate) {
          _fromDate = picked;
          // If toDate is before fromDate, clear toDate
          if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
            _toDate = null;
          }
        } else {
          _toDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        }
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select Date';
    return DateFormat('dd MMM yyyy').format(date);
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
              ? (isLandscape ? height * 0.90 : height * 0.86)
              : height * 0.85,
        ),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: isTablet
              ? BorderRadius.circular(20)
              : BorderRadius.vertical(top: Radius.circular(width * 0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: isTablet ? 30 : width * 0.06,
              offset: isTablet ? const Offset(0, 8) : const Offset(0, -4),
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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.01),
                  // Close button for initial dialog
                  if (widget.isInitial)
                    Align(
                      alignment: Alignment.topRight,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: AppColors.mediumGrey,
                          ),
                        ),
                      ),
                    ),
                  if (!widget.isInitial)
                    Center(
                      child: Container(
                        width: width * 0.12,
                        height: height * 0.005,
                        decoration: BoxDecoration(
                          color: AppColors.mediumGrey,
                          borderRadius: BorderRadius.circular(width * 0.015),
                        ),
                      ),
                    ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: widget.isInitial
                          ? 'Select Date Range'
                          : 'Filter Purchase Report',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  if (widget.isInitial) ...[
                    SizedBox(height: height * 0.01),
                    Center(
                      child: AppText(
                        text: 'Choose a date range to view purchase data',
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: height * 0.025),
                  // Quick selection buttons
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
                      _buildQuickOption('Today'),
                      SizedBox(width: width * 0.02),
                      _buildQuickOption('This Week'),
                      SizedBox(width: width * 0.02),
                      _buildQuickOption('This Month'),
                    ],
                  ),
                  SizedBox(height: height * 0.02),
                  // Date Range section
                  AppText(
                    text: 'Date Range',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateField(
                          label: 'From Date',
                          date: _fromDate,
                          onTap: () => _selectDate(context, true),
                        ),
                      ),
                      SizedBox(width: width * 0.04),
                      Expanded(
                        child: _buildDateField(
                          label: 'To Date',
                          date: _toDate,
                          onTap: () => _selectDate(context, false),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.025),
                  // Branch dropdown
                  AppText(
                    text: 'Branch',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  Consumer<BranchController>(
                    builder: (context, branchController, child) {
                      return Container(
                        height: height * 0.06,
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        child: DropdownButton<int>(
                          value: _selectedBranchId,
                          isExpanded: true,
                          underline: const SizedBox(),
                          hint: AppText(
                            text: 'Select Branch',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          dropdownColor: AppColors.whiteColor,
                          iconEnabledColor: AppColors.primaryTextColor,
                          style: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.primaryTextColor,
                          ),
                          items: branchController.branches.map((
                            GetBranchResponseModel branch,
                          ) {
                            return DropdownMenuItem<int>(
                              value: branch.id,
                              child: Text(branch.branchName ?? 'Unknown'),
                            );
                          }).toList(),
                          onChanged: (int? value) {
                            setState(() {
                              _selectedBranchId = value;
                              // Clear item selection when branch changes
                              if (widget.showItemFilter) {
                                _selectedItemId = null;
                                _selectedItemName = null;
                                _itemSearchController.clear();
                                _itemSuggestions = [];
                                _showItemSuggestions = false;
                              }
                            });
                          },
                        ),
                      );
                    },
                  ),
                  SizedBox(height: height * 0.025),
                  // Item dropdown (only show for Item Details report)
                  if (widget.showItemFilter) ...[
                    AppText(
                      text: 'Item (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildItemSearchField(),
                    SizedBox(height: height * 0.025),
                  ],
                  // Category dropdown (only show for Category Details report)
                  if (widget.showCategoryFilter) ...[
                    AppText(
                      text: 'Category (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    Consumer<PurchaseReportController>(
                      builder: (context, reportController, child) {
                        return Container(
                          height: height * 0.06,
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.grey[300]!,
                              width: 1,
                            ),
                          ),
                          child: DropdownButton<int>(
                            value: _selectedCategoryId,
                            isExpanded: true,
                            underline: const SizedBox(),
                            hint: AppText(
                              text: reportController.posCategories.isEmpty
                                  ? 'Loading Categories...'
                                  : 'Select Category',
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                            dropdownColor: AppColors.whiteColor,
                            iconEnabledColor: AppColors.primaryTextColor,
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            items: reportController.posCategories.map((
                              PosCategory category,
                            ) {
                              return DropdownMenuItem<int>(
                                value: category.id,
                                child: Text(category.categoryName ?? 'Unknown'),
                              );
                            }).toList(),
                            onChanged: reportController.posCategories.isEmpty
                                ? null
                                : (int? value) {
                                    setState(() {
                                      _selectedCategoryId = value;
                                      _selectedCategoryName = reportController
                                          .posCategories
                                          .firstWhere((c) => c.id == value)
                                          .categoryName;
                                    });
                                  },
                          ),
                        );
                      },
                    ),
                    SizedBox(height: height * 0.025),
                  ],
                  // Manufacturer dropdown (only show for Manufacturer Details report)
                  if (widget.showManufacturerFilter) ...[
                    AppText(
                      text: 'Manufacturer (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    Consumer<ManufactureController>(
                      builder: (context, manufacturerController, child) {
                        return Container(
                          height: height * 0.06,
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.grey[300]!,
                              width: 1,
                            ),
                          ),
                          child: DropdownButton<int>(
                            value: _selectedManufacturerId,
                            isExpanded: true,
                            underline: const SizedBox(),
                            hint: AppText(
                              text:
                                  manufacturerController
                                      .getAllManufacture
                                      .isEmpty
                                  ? 'Loading Manufacturers...'
                                  : 'Select Manufacturer',
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                            dropdownColor: AppColors.whiteColor,
                            iconEnabledColor: AppColors.primaryTextColor,
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            items: manufacturerController.getAllManufacture.map(
                              (GetAllManufacture manufacturer) {
                                return DropdownMenuItem<int>(
                                  value: manufacturer.id,
                                  child: Text(manufacturer.name ?? 'Unknown'),
                                );
                              },
                            ).toList(),
                            onChanged:
                                manufacturerController.getAllManufacture.isEmpty
                                ? null
                                : (int? value) {
                                    setState(() {
                                      _selectedManufacturerId = value;
                                      _selectedManufacturerName =
                                          manufacturerController
                                              .getAllManufacture
                                              .firstWhere((m) => m.id == value)
                                              .name;
                                    });
                                  },
                          ),
                        );
                      },
                    ),
                    SizedBox(height: height * 0.025),
                  ],
                  // Vendor search (hide for Category Details and Manufacturer Details report)
                  if (!widget.showCategoryFilter &&
                      !widget.showManufacturerFilter) ...[
                    AppText(
                      text: 'Vendor (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    Consumer<VenderController>(
                      builder: (context, vendorController, child) {
                        return Container(
                          height: height * 0.06,
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.grey[300]!,
                              width: 1,
                            ),
                          ),
                          child: DropdownButton<int>(
                            value: _selectedVendorId,
                            isExpanded: true,
                            underline: const SizedBox(),
                            hint: AppText(
                              text: 'Select Vendor',
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                            dropdownColor: AppColors.whiteColor,
                            iconEnabledColor: AppColors.primaryTextColor,
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            items: vendorController.allVendors.map((
                              GetVenderResponseModel vendor,
                            ) {
                              return DropdownMenuItem<int>(
                                value: vendor.id,
                                child: Text(vendor.vendorName ?? 'Unknown'),
                              );
                            }).toList(),
                            onChanged: (int? value) {
                              setState(() {
                                _selectedVendorId = value;
                                _selectedVendorName = vendorController
                                    .allVendors
                                    .firstWhere((v) => v.id == value)
                                    .vendorName;
                              });
                            },
                          ),
                        );
                      },
                    ),
                    SizedBox(height: height * 0.03),
                  ],
                  // Action buttons
                  Row(
                    children: [
                      if (!widget.isInitial)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context, {'reset': true});
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.redColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Reset',
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                AppColors.redColor,
                              ),
                            ),
                          ),
                        ),
                      if (!widget.isInitial) SizedBox(width: width * 0.03),
                      Expanded(
                        flex: widget.isInitial ? 1 : 1,
                        child: ElevatedButton(
                          onPressed: _fromDate != null && _toDate != null
                              ? () {
                                  Navigator.pop(context, {
                                    'fromDate': _fromDate,
                                    'toDate': _toDate,
                                    'vendorName': _selectedVendorName,
                                    'vendorId': _selectedVendorId,
                                    'branchId': _selectedBranchId,
                                    'itemName': _selectedItemName,
                                    'itemId': _selectedItemId,
                                    'categoryName': _selectedCategoryName,
                                    'categoryId': _selectedCategoryId,
                                    'manufacturerName':
                                        _selectedManufacturerName,
                                    'manufacturerId': _selectedManufacturerId,
                                  });
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlueColor,
                            disabledBackgroundColor: Colors.grey[300],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: AppText(
                            text: 'Apply Filter',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              _fromDate != null && _toDate != null
                                  ? Colors.white
                                  : AppColors.mediumGrey,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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

  Widget _buildItemSearchField() {
    return Column(
      key: _itemFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _itemSearchController,
            focusNode: _itemFocusNode,
            onChanged: (value) {
              _searchProduct(value);
              if (value.isEmpty) {
                _selectedItemName = null;
                _selectedItemId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search item by name or code',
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
              suffixIcon: _itemSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _itemSearchController.clear();
                          _selectedItemName = null;
                          _selectedItemId = null;
                          _itemSuggestions = [];
                          _showItemSuggestions = false;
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
        if (_showItemSuggestions && _itemSuggestions.isNotEmpty)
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
              itemCount: _itemSuggestions.length,
              itemBuilder: (context, index) {
                final entry = _itemSuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedItemName = entry.displayName;
                      _selectedItemId = entry.productId;
                      _itemSearchController.text = entry.displayName;
                      _showItemSuggestions = false;
                      _itemSuggestions = [];
                    });
                    _itemFocusNode.unfocus();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: index < _itemSuggestions.length - 1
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

  Widget _buildQuickOption(String label) {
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
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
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
                  SizedBox(height: 4),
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
              color: AppColors.primaryBlueColor,
            ),
          ],
        ),
      ),
    );
  }
}
