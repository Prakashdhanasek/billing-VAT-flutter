import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_vender_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TaxFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final String? initialPartyName;
  final int? initialCustomerId;
  final String? initialVendorName;
  final int? initialVendorId;
  final int? initialBranchId;
  final bool isInitial;
  final bool showVendorFilter;
  final bool showCustomerFilter;
  final bool showSaleTypeFilter;
  final String? initialSaleType;
  final bool showBillTypeFilter;
  final String? initialBillType;

  const TaxFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.initialPartyName,
    this.initialCustomerId,
    this.initialVendorName,
    this.initialVendorId,
    this.initialBranchId,
    this.isInitial = false,
    this.showVendorFilter = false,
    this.showCustomerFilter = true,
    this.showSaleTypeFilter = false,
    this.initialSaleType,
    this.showBillTypeFilter = false,
    this.initialBillType,
  });

  @override
  State<TaxFilterDialog> createState() => _TaxFilterDialogState();
}

class _TaxFilterDialogState extends State<TaxFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedPartyName;
  int? _selectedCustomerId;
  String? _selectedVendorName;
  int? _selectedVendorId;
  int? _selectedBranchId;
  String _selectedQuickOption = '';
  String _selectedSaleType = 'all';
  String _selectedBillType = 'B2B';

  final TextEditingController _partySearchController = TextEditingController();
  final TextEditingController _vendorSearchController = TextEditingController();
  final FocusNode _partyFocusNode = FocusNode();
  final FocusNode _vendorFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _partyFieldKey = GlobalKey();
  final GlobalKey _vendorFieldKey = GlobalKey();
  List<GetCustomersResponsetModel> _partySuggestions = [];
  List<GetVenderResponseModel> _vendorSuggestions = [];
  bool _showSuggestions = false;
  bool _showVendorSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedPartyName = widget.initialPartyName;
    _selectedCustomerId = widget.initialCustomerId;
    _selectedVendorName = widget.initialVendorName;
    _selectedVendorId = widget.initialVendorId;
    _selectedBranchId = widget.initialBranchId;
    _selectedSaleType = widget.initialSaleType != null &&
            ['all', 'sale', 'localsale'].contains(widget.initialSaleType)
        ? widget.initialSaleType!
        : 'all';

    _selectedBillType = widget.initialBillType != null &&
            ['B2B', 'B2C', 'HSN-B2B', 'HSN-B2C'].contains(widget.initialBillType)
        ? widget.initialBillType!
        : 'B2B';

    // Restore quick option chip selection from initial dates
    _selectedQuickOption = _inferQuickOption(
      widget.initialFromDate,
      widget.initialToDate,
    );
    if (_selectedPartyName != null) {
      _partySearchController.text = _selectedPartyName!;
    }
    if (_selectedVendorName != null) {
      _vendorSearchController.text = _selectedVendorName!;
    }

    // Set default to today if initial
    if (widget.isInitial && _fromDate == null && _toDate == null) {
      _selectQuickOption('Today');
    }

    // Fetch branches, customers, and vendors
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
      if (widget.showCustomerFilter) {
        final customerController = context.read<CustomerController>();
        if (customerController.allCustomers.isEmpty) {
          customerController.getCustomers(context: context);
        }
      }
      if (widget.showVendorFilter) {
        final vendorController = context.read<VenderController>();
        if (vendorController.allVendors.isEmpty) {
          vendorController.getVendors(context: context);
        }
      }
    });

    _partyFocusNode.addListener(() {
      if (_partyFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_partyFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showSuggestions = false;
            });
          }
        });
      }
    });

    _vendorFocusNode.addListener(() {
      if (_vendorFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_vendorFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showVendorSuggestions = false;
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
    _vendorSearchController.dispose();
    _partyFocusNode.dispose();
    _vendorFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _inferQuickOption(DateTime? from, DateTime? to) {
    if (from == null || to == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    if (from == today && to == todayEnd) return 'Today';

    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    if (from == startOfWeek && to == todayEnd) return 'This Week';

    final startOfMonth = DateTime(now.year, now.month, 1);
    if (from == startOfMonth && to == todayEnd) return 'This Month';

    return '';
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
          final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
          _fromDate = DateTime(
            startOfWeek.year,
            startOfWeek.month,
            startOfWeek.day,
          );
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Month':
          _fromDate = DateTime(now.year, now.month, 1);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
      }
    });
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
        _selectedQuickOption = '';
        if (isFromDate) {
          _fromDate = picked;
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
                (customer.name?.toLowerCase().contains(query.toLowerCase()) ??
                    false) ||
                (customer.mobileNumber?.toLowerCase().contains(query.toLowerCase()) ??
                    false) ||
                (customer.customersId?.toLowerCase().contains(query.toLowerCase()) ??
                    false),
          )
          .where((customer) => (customer.name ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showSuggestions = _partySuggestions.isNotEmpty;
    });

    if (_partySuggestions.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_partyFieldKey);
      });
    }
  }

  void _searchVendor(String query) {
    if (query.isEmpty) {
      setState(() {
        _vendorSuggestions = [];
        _showVendorSuggestions = false;
      });
      return;
    }

    final vendorController = context.read<VenderController>();
    final vendors = vendorController.allVendors;

    setState(() {
      _vendorSuggestions = vendors
          .where(
            (vendor) =>
                (vendor.vendorName?.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ??
                    false) ||
                (vendor.vendorCode?.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ??
                    false),
          )
          .where((vendor) => (vendor.vendorName ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showVendorSuggestions = _vendorSuggestions.isNotEmpty;
    });

    if (_vendorSuggestions.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_vendorFieldKey);
      });
    }
  }

  void _scrollToField(GlobalKey fieldKey) {
    final context = fieldKey.currentContext;
    if (context != null && mounted) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.3,
      );
    }
  }

  void _selectParty(GetCustomersResponsetModel customer) {
    setState(() {
      _selectedPartyName = customer.name;
      _selectedCustomerId = customer.id;
      _partySearchController.text = customer.name ?? '';
      _showSuggestions = false;
      _partySuggestions = [];
    });
  }

  void _selectVendor(GetVenderResponseModel vendor) {
    setState(() {
      _selectedVendorName = vendor.vendorName;
      _selectedVendorId = vendor.id;
      _vendorSearchController.text = vendor.vendorName ?? '';
      _showVendorSuggestions = false;
      _vendorSuggestions = [];
    });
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
                          : 'Filter Tax Report',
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
                            'Please select from and to date to view tax report',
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

                  // Sale Type filter (for Sales Tax Split Summary Report)
                  if (widget.showSaleTypeFilter) ...[
                    AppText(
                      text: 'Sale Type',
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

                  // Bill Type filter (for GSTR1)
                  if (widget.showBillTypeFilter) ...[
                    AppText(
                      text: 'Bill Type',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildBillTypeDropdown(),
                    SizedBox(height: height * 0.02),
                  ],

                  // Party/Customer or Vendor Search based on report type
                  if (widget.showVendorFilter) ...[
                    AppText(
                      text: 'Vendor (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildVendorSearchField(),
                  ] else if (widget.showCustomerFilter) ...[
                    AppText(
                      text: 'Customer (Optional)',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.012),
                    _buildPartySearchField(),
                  ],
                  SizedBox(height: height * 0.025),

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

  Widget _buildBillTypeDropdown() {
    final billTypeOptions = {
      'B2B': 'B2B',
      'B2C': 'B2C',
      'HSN-B2B': 'HSN-B2B',
      'HSN-B2C': 'HSN-B2C',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedBillType,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: AppColors.mediumGrey),
          dropdownColor: AppColors.whiteColor,
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          items: billTypeOptions.entries.map((entry) {
            return DropdownMenuItem<String>(
              value: entry.value,
              child: AppText(
                text: entry.key,
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            );
          }).toList(),
          onChanged: (String? value) {
            if (value != null) {
              setState(() {
                _selectedBillType = value;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildSaleTypeDropdown() {
    // label → API value
    final saleTypeOptions = {
      'All': 'all',
      'Sale': 'sale',
      'Local Sale': 'localsale',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSaleType,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: AppColors.mediumGrey),
          dropdownColor: AppColors.whiteColor,
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          items: saleTypeOptions.entries.map((entry) {
            return DropdownMenuItem<String>(
              value: entry.value,
              child: AppText(
                text: entry.key,
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            );
          }).toList(),
          onChanged: (String? value) {
            if (value != null) {
              setState(() {
                _selectedSaleType = value;
              });
            }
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
              hintText: 'Search by name, phone or customer ID',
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
        if (_showSuggestions && _partySuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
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
              padding: EdgeInsets.zero,
              itemCount: _partySuggestions.length,
              itemBuilder: (context, index) {
                final customer = _partySuggestions[index];
                return InkWell(
                  onTap: () => _selectParty(customer),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: index < _partySuggestions.length - 1
                          ? Border(
                              bottom: BorderSide(
                                color: AppColors.borderColor.withOpacity(0.5),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: AppText(
                                      text: customer.name ?? 'Unknown',
                                      style: appTextStyle(
                                        13,
                                        FontWeight.w600,
                                        AppColors.primaryTextColor,
                                      ),
                                    ),
                                  ),
                                  if (customer.customersId != null &&
                                      customer.customersId!.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: AppText(
                                        text: customer.customersId!,
                                        style: appTextStyle(
                                          10,
                                          FontWeight.w600,
                                          AppColors.primaryBlueColor,
                                        ),
                                      ),
                                    ),
                                ],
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

  Widget _buildVendorSearchField() {
    return Column(
      key: _vendorFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _vendorSearchController,
            focusNode: _vendorFocusNode,
            onChanged: (value) {
              _searchVendor(value);
              if (value.isEmpty) {
                _selectedVendorName = null;
                _selectedVendorId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search vendor by name or code',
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
              suffixIcon: _vendorSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _vendorSearchController.clear();
                          _selectedVendorName = null;
                          _selectedVendorId = null;
                          _vendorSuggestions = [];
                          _showVendorSuggestions = false;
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
        if (_showVendorSuggestions && _vendorSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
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
              padding: EdgeInsets.zero,
              itemCount: _vendorSuggestions.length,
              itemBuilder: (context, index) {
                final vendor = _vendorSuggestions[index];
                return InkWell(
                  onTap: () => _selectVendor(vendor),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: index < _vendorSuggestions.length - 1
                          ? Border(
                              bottom: BorderSide(
                                color: AppColors.borderColor.withOpacity(0.5),
                              ),
                            )
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: vendor.vendorName ?? 'Unknown',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        if (vendor.vendorCode != null &&
                            vendor.vendorCode!.isNotEmpty)
                          AppText(
                            text: vendor.vendorCode!,
                            style: appTextStyle(
                              11,
                              FontWeight.w400,
                              AppColors.mediumGrey,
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
                        'vendorName': _selectedVendorName,
                        'vendorId': _selectedVendorId,
                        'branchId': _selectedBranchId,
                        'saleType': _selectedSaleType,
                        'billType': _selectedBillType,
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
