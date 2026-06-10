import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class SalesFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final String? initialPartyName;
  final int? initialCustomerId;
  final int? initialBranchId;
  final String? initialItemName;
  final int? initialItemId;
  final bool isInitial;
  final bool showItemFilter;
  final bool showAreaFilter;
  final String? initialAreaName;
  final bool showSaleTypeFilter;
  final String initialSaleType;
  final bool showPartyFilter;

  const SalesFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.initialPartyName,
    this.initialCustomerId,
    this.initialBranchId,
    this.initialItemName,
    this.initialItemId,
    this.isInitial = false,
    this.showItemFilter = false,
    this.showAreaFilter = false,
    this.initialAreaName,
    this.showSaleTypeFilter = false,
    this.initialSaleType = 'all',
    this.showPartyFilter = true,
  });

  @override
  State<SalesFilterDialog> createState() => _SalesFilterDialogState();
}

class _SalesFilterDialogState extends State<SalesFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedPartyName;
  int? _selectedCustomerId;
  int? _selectedBranchId;
  String? _selectedItemName;
  int? _selectedItemId;
  String? _selectedAreaName;
  String _selectedQuickOption = '';
  String _selectedSaleType = 'all';

  static const List<Map<String, String>> _saleTypeOptions = [
    {'label': 'All', 'value': 'all'},
    {'label': 'Sale', 'value': 'sale'},
    {'label': 'Local Sale', 'value': 'localsale'},
  ];

  final TextEditingController _partySearchController = TextEditingController();
  final TextEditingController _itemSearchController = TextEditingController();
  final FocusNode _partyFocusNode = FocusNode();
  final FocusNode _itemFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _partyFieldKey = GlobalKey();
  final GlobalKey _itemFieldKey = GlobalKey();
  List<GetCustomersResponsetModel> _partySuggestions = [];
  List<ItemsResponseModel> _itemSuggestions = [];
  bool _showSuggestions = false;
  bool _showItemSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedPartyName = widget.initialPartyName;
    _selectedCustomerId = widget.initialCustomerId;
    _selectedBranchId = widget.initialBranchId;
    _selectedItemName = widget.initialItemName;
    _selectedItemId = widget.initialItemId;
    _selectedAreaName = widget.initialAreaName;
    _selectedSaleType = widget.initialSaleType;
    if (_selectedPartyName != null) {
      _partySearchController.text = _selectedPartyName!;
    }
    if (_selectedItemName != null) {
      _itemSearchController.text = _selectedItemName!;
    }

      // Restore the quick-option chip that matches the saved dates
      _selectedQuickOption = _detectQuickOption(_fromDate, _toDate);

      // Set default to today if initial
    if (widget.isInitial && _fromDate == null && _toDate == null) {
      _selectQuickOption('Today');
    }

    // Fetch branches, customers, and items
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
      final customerController = context.read<CustomerController>();
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }
      if (widget.showItemFilter) {
        final itemsController = context.read<ItemsController>();
        if (itemsController.allItems.isEmpty) {
          itemsController.getItems(context: context);
        }
      }
      if (widget.showAreaFilter) {
        final areaController = context.read<AreaController>();
        if (areaController.areas.isEmpty) {
          areaController.fetchAreas(context: context);
        }
      }
    });

    _partyFocusNode.addListener(() {
      if (_partyFocusNode.hasFocus) {
        // Scroll to party field when focused
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_partyFieldKey.currentContext != null) {
            Scrollable.ensureVisible(
              _partyFieldKey.currentContext!,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            );
          }
        });
      } else {
        // Delay hiding suggestions to allow tap to register
        Future.delayed(const Duration(milliseconds: 200), () {
          if (!_partyFocusNode.hasFocus && mounted) {
            setState(() {
              _showSuggestions = false;
            });
          }
        });
      }
    });

    _itemFocusNode.addListener(() {
      if (_itemFocusNode.hasFocus) {
        // Scroll to item field when focused
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_itemFieldKey.currentContext != null) {
            Scrollable.ensureVisible(
              _itemFieldKey.currentContext!,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            );
          }
        });
      } else {
        // Delay hiding suggestions to allow tap to register
        Future.delayed(const Duration(milliseconds: 200), () {
          if (!_itemFocusNode.hasFocus && mounted) {
            setState(() {
              _showItemSuggestions = false;
            });
          }
        });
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

  @override
  void dispose() {
    _partySearchController.dispose();
    _itemSearchController.dispose();
    _partyFocusNode.dispose();
    _itemFocusNode.dispose();
    _scrollController.dispose();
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

  /// Returns the quick-option label whose date range matches [from]+[to],
  /// or '' if no preset matches.
  String _detectQuickOption(DateTime? from, DateTime? to) {
    if (from == null || to == null) return '';
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    if (from == todayStart && to == todayEnd) return 'Today';
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(monday.year, monday.month, monday.day);
    if (from == weekStart && to == todayEnd) return 'This Week';
    final monthStart = DateTime(now.year, now.month, 1);
    if (from == monthStart && to == todayEnd) return 'This Month';
    return '';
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

  void _searchParty(String query) {
    if (query.isEmpty) {
      setState(() {
        _partySuggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    final customerController = context.read<CustomerController>();
    final customers = customerController.allCustomers;

    setState(() {
      _partySuggestions = customers
          .where(
            (customer) =>
                (customer.name ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                (customer.mobileNumber ?? '').contains(query),
          )
          .where((customer) => (customer.name ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showSuggestions = _partySuggestions.isNotEmpty;
    });
  }

  void _searchItem(String query) {
    if (query.isEmpty) {
      setState(() {
        _itemSuggestions = [];
        _showItemSuggestions = false;
      });
      return;
    }

    final itemsController = context.read<ItemsController>();
    final items = itemsController.allItems;

    setState(() {
      _itemSuggestions = items
          .where(
            (item) =>
                (item.itemName ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                (item.itemCode ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .where((item) => (item.itemName ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showItemSuggestions = _itemSuggestions.isNotEmpty;
    });

    // Scroll to make suggestions visible
    if (_itemSuggestions.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_itemFieldKey.currentContext != null && mounted) {
          Scrollable.ensureVisible(
            _itemFieldKey.currentContext!,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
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
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;
    final bool isTablet = width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    if (isTablet) {
      return _buildTabletDialog(context, isLandscape, mediaQuery);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: width,
          constraints: BoxConstraints(maxHeight: height * 0.85),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(width * 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: width * 0.06,
                offset: const Offset(0, -4),
                spreadRadius: 0,
              ),
            ],
          ),
          child: SingleChildScrollView(
            controller: _scrollController,
            child: Padding(
              padding: EdgeInsets.only(
                left: width * 0.05,
                right: width * 0.05,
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
                          : 'Filter Sales Report',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  if (widget.isInitial) ...[
                    SizedBox(height: height * 0.008),
                    Center(
                      child: AppText(
                        text:
                            'Please select from and to date to view transactions',
                        style: appTextStyle(
                          12,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  SizedBox(height: height * 0.025),

                  // Quick Selection Options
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
                      SizedBox(width: width * 0.02),
                      _buildQuickOptionChip('This Week'),
                      SizedBox(width: width * 0.02),
                      _buildQuickOptionChip('This Month'),
                    ],
                  ),
                  SizedBox(height: height * 0.02),

                  // Date Range Section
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
                          label: 'From',
                          date: _fromDate,
                          onTap: () => _selectDate(context, true),
                        ),
                      ),
                      SizedBox(width: width * 0.03),
                      Expanded(
                        child: _buildDateField(
                          label: 'To',
                          date: _toDate,
                          onTap: () => _selectDate(context, false),
                        ),
                      ),
                    ],
                  ),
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

                  // Invoice Type (only for Day Book)
                  if (widget.showSaleTypeFilter) ...[
                    AppText(
                      text: 'Invoice Type',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildSaleTypeDropdown(),
                    SizedBox(height: height * 0.02),
                  ],

                  // Party/Customer Search
                  if (widget.showPartyFilter) ...[
                  AppText(
                    text: 'Party (Optional)',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  _buildPartySearchField(),
                  SizedBox(height: height * 0.02),
                  ],

                  // Item Search (only for Sales Profit Analysis)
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
                  ] else if (widget.showAreaFilter) ...[
                    AppText(
                      text: 'Area (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildAreaDropdown(),
                    SizedBox(height: height * 0.025),
                  ] else
                    SizedBox(height: height * 0.005),

                  // Buttons
                  _buildButtons(width),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────── TABLET DIALOG ───────────────────

  Widget _buildTabletDialog(
    BuildContext context,
    bool isLandscape,
    MediaQueryData mediaQuery,
  ) {
    final size = mediaQuery.size;
    final double maxW = isLandscape ? 680.0 : 540.0;
    final double maxH = isLandscape ? size.height * 0.90 : size.height * 0.82;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 60 : 40,
        vertical: isLandscape ? 16 : 40,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTabletHeader(context),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: isLandscape
                      ? _buildTabletLandscapeContent(context)
                      : _buildTabletPortraitContent(context),
                ),
              ),
              _buildTabletFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabletHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.filter_list_rounded,
              color: AppColors.primaryBlueColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          AppText(
            text: widget.isInitial ? 'Select Date Range' : 'Filter Sales Report',
            style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded, color: Colors.grey.shade500, size: 22),
            splashRadius: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFooter(BuildContext context) {
    final bool canApply = _fromDate != null && _toDate != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          if (!widget.isInitial) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, {'reset': true}),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlueColor,
                  side: BorderSide(
                    color: AppColors.primaryBlueColor.withOpacity(0.6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: canApply
                  ? () {
                      Navigator.pop(context, {
                        'fromDate': _fromDate,
                        'toDate': _toDate,
                        'partyName': _selectedPartyName,
                        'customerId': _selectedCustomerId,
                        'branchId': _selectedBranchId,
                        'itemName': _selectedItemName,
                        'itemId': _selectedItemId,
                        'areaName': _selectedAreaName,
                        'saleType': widget.showSaleTypeFilter ? _selectedSaleType : 'all',
                      });
                    }
                  : null,
              icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
              label: const Text('Apply Filters'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                disabledBackgroundColor:
                    AppColors.primaryBlueColor.withOpacity(0.4),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletPortraitContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        _buildSectionLabel('Quick Selection'),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildQuickOptionChip('Today'),
            const SizedBox(width: 10),
            _buildQuickOptionChip('This Week'),
            const SizedBox(width: 10),
            _buildQuickOptionChip('This Month'),
          ],
        ),
        const SizedBox(height: 20),
        _buildSectionLabel('Date Range'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDateField(
                label: 'From',
                date: _fromDate,
                onTap: () => _selectDate(context, true),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDateField(
                label: 'To',
                date: _toDate,
                onTap: () => _selectDate(context, false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSectionLabel('Branch'),
        const SizedBox(height: 12),
        _buildBranchDropdown(),
        if (widget.showSaleTypeFilter) ...[
          const SizedBox(height: 20),
          _buildSectionLabel('Invoice Type'),
          const SizedBox(height: 12),
          _buildSaleTypeDropdown(),
        ],
        const SizedBox(height: 20),
        if (widget.showPartyFilter) ...[  
          _buildSectionLabel('Party (Optional)'),
          const SizedBox(height: 12),
          _buildPartySearchField(),
        ],
        if (widget.showItemFilter) ...[
          const SizedBox(height: 20),
          _buildSectionLabel('Item (Optional)'),
          const SizedBox(height: 12),
          _buildItemSearchField(),
        ],
        if (widget.showAreaFilter) ...[
          const SizedBox(height: 20),
          _buildSectionLabel('Area (Optional)'),
          const SizedBox(height: 12),
          _buildAreaDropdown(),
        ],
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildTabletLandscapeContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left column: Quick Selection + Date Range + Branch
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel('Quick Selection'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildQuickOptionChip('Today'),
                      _buildQuickOptionChip('This Week'),
                      _buildQuickOptionChip('This Month'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildSectionLabel('Date Range'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateField(
                          label: 'From',
                          date: _fromDate,
                          onTap: () => _selectDate(context, true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDateField(
                          label: 'To',
                          date: _toDate,
                          onTap: () => _selectDate(context, false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildSectionLabel('Branch'),
                  const SizedBox(height: 12),
                  _buildBranchDropdown(),
                  if (widget.showSaleTypeFilter) ...[  
                    const SizedBox(height: 20),
                    _buildSectionLabel('Invoice Type'),
                    const SizedBox(height: 12),
                    _buildSaleTypeDropdown(),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 24),
            // Right column: Party + Item
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showPartyFilter) ...[  
                    _buildSectionLabel('Party (Optional)'),
                    const SizedBox(height: 12),
                    _buildPartySearchField(),
                  ],
                  if (widget.showItemFilter) ...[
                    const SizedBox(height: 20),
                    _buildSectionLabel('Item (Optional)'),
                    const SizedBox(height: 12),
                    _buildItemSearchField(),
                  ],
                  if (widget.showAreaFilter) ...[
                    const SizedBox(height: 20),
                    _buildSectionLabel('Area (Optional)'),
                    const SizedBox(height: 12),
                    _buildAreaDropdown(),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return AppText(
      text: text,
      style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
    );
  }

  // ─────────────────── MOBILE CONTENT ───────────────────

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
                      11,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                  SizedBox(height: 4),
                  AppText(
                    text: _formatDate(date),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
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

  Widget _buildSaleTypeDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSaleType,
          isExpanded: true,
          dropdownColor: Colors.white,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.primaryTextColor,
          ),
          items: _saleTypeOptions
              .map(
                (opt) => DropdownMenuItem<String>(
                  value: opt['value'],
                  child: AppText(
                    text: opt['label']!,
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedSaleType = val);
          },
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

  Widget _buildAreaDropdown() {
    return Consumer<AreaController>(
      builder: (context, areaController, child) {
        final areas = areaController.areas;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedAreaName,
              isExpanded: true,
              hint: AppText(
                text: areaController.isLoading
                    ? 'Loading areas...'
                    : 'All Areas',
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
              items: [
                DropdownMenuItem<String>(
                  value: null,
                  child: AppText(
                    text: 'All Areas',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
                ...areas.map((area) {
                  return DropdownMenuItem<String>(
                    value: area.areaName,
                    child: AppText(
                      text: area.areaName ?? 'Unknown',
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  );
                }),
              ],
              onChanged: (String? value) {
                setState(() {
                  _selectedAreaName = value;
                });
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildPartySearchField() {
    return Column(
      key: _partyFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _partySearchController,
            focusNode: _partyFocusNode,
            onChanged: (value) {
              _searchParty(value);
              if (value.isEmpty) {
                _selectedPartyName = null;
                _selectedCustomerId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search customer by name or phone',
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
              suffixIcon: _partySearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _partySearchController.clear();
                          _selectedPartyName = null;
                          _selectedCustomerId = null;
                          _partySuggestions = [];
                          _showSuggestions = false;
                        });
                      },
                      child: Icon(
                        Icons.close,
                        color: AppColors.mediumGrey,
                        size: 18,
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
        // Suggestions dropdown
        if (_showSuggestions)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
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
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _partySuggestions.length,
              itemBuilder: (context, index) {
                final customer = _partySuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _partySearchController.text = customer.name ?? '';
                      _selectedPartyName = customer.name;
                      _selectedCustomerId = customer.id;
                      _showSuggestions = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: index < _partySuggestions.length - 1
                          ? Border(
                              bottom: BorderSide(
                                color: Colors.grey[200]!,
                                width: 1,
                              ),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 18,
                          color: AppColors.mediumGrey,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: customer.name ?? '',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              if (customer.mobileNumber != null &&
                                  customer.mobileNumber!.isNotEmpty)
                                AppText(
                                  text: customer.mobileNumber!,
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
              _searchItem(value);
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
                        Icons.close,
                        color: AppColors.mediumGrey,
                        size: 18,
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
        // Item Suggestions dropdown
        if (_showItemSuggestions)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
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
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _itemSuggestions.length,
              itemBuilder: (context, index) {
                final item = _itemSuggestions[index];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _itemSearchController.text = item.itemName ?? '';
                      _selectedItemName = item.itemName;
                      _selectedItemId = item.id;
                      _showItemSuggestions = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: index < _itemSuggestions.length - 1
                          ? Border(
                              bottom: BorderSide(
                                color: Colors.grey[200]!,
                                width: 1,
                              ),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 18,
                          color: AppColors.mediumGrey,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: item.itemName ?? '',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              if (item.itemCode != null &&
                                  item.itemCode!.isNotEmpty)
                                AppText(
                                  text: item.itemCode!,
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

  Widget _buildButtons(double width) {
    final bool canApply = _fromDate != null && _toDate != null;

    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          if (!widget.isInitial) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context, {'reset': true});
                },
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
          ],
          Expanded(
            child: ElevatedButton(
              onPressed: canApply
                  ? () {
                      Navigator.pop(context, {
                        'fromDate': _fromDate,
                        'toDate': _toDate,
                        'partyName': _selectedPartyName,
                        'customerId': _selectedCustomerId,
                        'branchId': _selectedBranchId,
                        'itemName': _selectedItemName,
                        'itemId': _selectedItemId,
                        'areaName': _selectedAreaName,
                        'saleType': widget.showSaleTypeFilter ? _selectedSaleType : 'all',
                      });
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                disabledBackgroundColor: AppColors.primaryBlueColor.withOpacity(
                  0.4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Apply',
                style: appTextStyle(16, FontWeight.w600, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
