import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AccountsFilterDialog extends StatefulWidget {
  final String? selectedReportType;
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final String? initialCustomerName;
  final int? initialCustomerId;
  final int? initialBranchId;
  final String? initialSaleType;
  final String? initialVoucherType;
  final int? initialLedgerId;
  final String? initialLedgerName;
  final bool isInitial;

  const AccountsFilterDialog({
    super.key,
    this.selectedReportType,
    this.initialFromDate,
    this.initialToDate,
    this.initialCustomerName,
    this.initialCustomerId,
    this.initialBranchId,
    this.initialSaleType,
    this.initialVoucherType,
    this.initialLedgerId,
    this.initialLedgerName,
    this.isInitial = false,
  });

  @override
  State<AccountsFilterDialog> createState() => _AccountsFilterDialogState();
}

class _AccountsFilterDialogState extends State<AccountsFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedCustomerName;
  int? _selectedCustomerId;
  int? _selectedBranchId;
  String _selectedSaleType = 'all';
  String _selectedVoucherType = 'All';
  int? _selectedLedgerId;
  String? _selectedLedgerName;
  String _selectedQuickOption = '';

  final TextEditingController _customerSearchController =
      TextEditingController();
  final FocusNode _customerFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _customerFieldKey = GlobalKey();
  final GlobalKey _ledgerFieldKey = GlobalKey();
  List<GetCustomersResponsetModel> _customerSuggestions = [];
  bool _showSuggestions = false;

  final TextEditingController _ledgerSearchController = TextEditingController();
  final FocusNode _ledgerFocusNode = FocusNode();
  List<GetLedgerResponseModel> _ledgerSuggestions = [];
  bool _showLedgerSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedCustomerName = widget.initialCustomerName;
    _selectedCustomerId = widget.initialCustomerId;
    _selectedBranchId = widget.initialBranchId;
    _selectedSaleType =
        widget.initialSaleType != null &&
                ['all', 'sale', 'localsale'].contains(widget.initialSaleType)
            ? widget.initialSaleType!
            : 'all';
    _selectedVoucherType =
      widget.initialVoucherType != null &&
          ['All', 'PaymentVoucher', 'ReceiptVoucher'].contains(widget.initialVoucherType)
        ? widget.initialVoucherType!
        : 'All';
    _selectedLedgerId = widget.initialLedgerId;
    _selectedLedgerName = widget.initialLedgerName;

    _selectedQuickOption = _inferQuickOption(
      widget.initialFromDate,
      widget.initialToDate,
    );

    if (_selectedCustomerName != null) {
      _customerSearchController.text = _selectedCustomerName!;
    }
    if (_selectedLedgerName != null) {
      _ledgerSearchController.text = _selectedLedgerName!;
    }

    if (widget.isInitial && _fromDate == null && _toDate == null) {
      _selectQuickOption('Today');
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
      final customerController = context.read<CustomerController>();
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }
    });

    _customerFocusNode.addListener(() {
      if (_customerFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_customerFieldKey);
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

    _ledgerFocusNode.addListener(() {
      if (_ledgerFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _scrollToField(_ledgerFieldKey);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showLedgerSuggestions = false;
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
    if (_selectedBranchId == null && branchController.branches.isNotEmpty) {
      setState(() {
        _selectedBranchId = branchController.branches.first.id;
      });
    }
  }

  @override
  void dispose() {
    _customerSearchController.dispose();
    _customerFocusNode.dispose();
    _ledgerSearchController.dispose();
    _ledgerFocusNode.dispose();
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

  void _searchCustomer(String query) {
    if (query.isEmpty) {
      setState(() {
        _customerSuggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    final customerController = context.read<CustomerController>();
    final customers = customerController.allCustomers;

    setState(() {
      _customerSuggestions = customers
          .where(
            (c) =>
                (c.name?.toLowerCase().contains(query.toLowerCase()) ??
                    false) ||
                (c.mobileNumber?.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ??
                    false) ||
                (c.customersId?.toLowerCase().contains(query.toLowerCase()) ??
                    false),
          )
          .where((c) => (c.name ?? '').isNotEmpty)
          .take(5)
          .toList();
      _showSuggestions = _customerSuggestions.isNotEmpty;
    });

    if (_customerSuggestions.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_customerFieldKey);
      });
    }
  }

  void _scrollToField(GlobalKey fieldKey) {
    final ctx = fieldKey.currentContext;
    if (ctx != null && mounted) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.3,
      );
    }
  }

  void _selectCustomer(GetCustomersResponsetModel customer) {
    setState(() {
      _selectedCustomerName = customer.name;
      _selectedCustomerId = customer.id;
      _customerSearchController.text = customer.name ?? '';
      _showSuggestions = false;
      _customerSuggestions = [];
    });
  }

  Future<void> _searchLedger(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _ledgerSuggestions = [];
        _showLedgerSuggestions = false;
      });
      return;
    }

    if (_selectedBranchId == null) {
      setState(() {
        _ledgerSuggestions = [];
        _showLedgerSuggestions = false;
      });
      return;
    }

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final q = query.toLowerCase();
        final branchLedgers = await (db.select(db.ledgers)
              ..where((l) => l.branchId.equals(_selectedBranchId!)))
            .get();

        final localLedgers = branchLedgers.where((l) {
          final title = l.title.toLowerCase();
          final code = (l.ledgerCode ?? '').toLowerCase();
          return title.contains(q) || code.contains(q);
        }).toList();

        setState(() {
          _ledgerSuggestions = localLedgers
              .map(
                (l) => GetLedgerResponseModel(
                  id: l.id,
                  title: l.title,
                  ledgerCode: l.ledgerCode,
                ),
              )
              .take(8)
              .toList();
          _showLedgerSuggestions = _ledgerSuggestions.isNotEmpty;
        });
      } else {
        final endpoint =
            '${ApiEndpoint.getLedger}/search?query=${Uri.encodeComponent(query)}&branchId=$_selectedBranchId';
        final response = await ApiProvider().get(endpoint, requiresAuth: true);

        if (response is List) {
          setState(() {
            _ledgerSuggestions = response
                .whereType<Map<String, dynamic>>()
                .map(GetLedgerResponseModel.fromJson)
                .toList();
            _showLedgerSuggestions = _ledgerSuggestions.isNotEmpty;
          });
        } else {
          setState(() {
            _ledgerSuggestions = [];
            _showLedgerSuggestions = false;
          });
        }
      }
    } catch (_) {
      setState(() {
        _ledgerSuggestions = [];
        _showLedgerSuggestions = false;
      });
    }

    if (_ledgerSuggestions.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollToField(_ledgerFieldKey);
      });
    }
  }

  void _selectLedger(GetLedgerResponseModel ledger) {
    setState(() {
      _selectedLedgerId = ledger.id;
      _selectedLedgerName = ledger.title;
      _ledgerSearchController.text = ledger.title ?? '';
      _showLedgerSuggestions = false;
      _ledgerSuggestions = [];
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
    final bool isVoucherReport = widget.selectedReportType == 'Voucher Report';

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
                if (widget.isInitial)
                  Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(4),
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
                        : 'Filter Accounts Report',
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
                          'Please select from and to date to view accounts report',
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

                // Quick Selection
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

                // Date Range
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

                // Branch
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

                if (!isVoucherReport) ...[
                  // Sale Type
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

                  // Customer
                  AppText(
                    text: 'Customer (Optional)',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  _buildCustomerSearchField(),
                  SizedBox(height: height * 0.025),
                ],

                if (isVoucherReport) ...[
                  AppText(
                    text: 'Voucher Type',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  _buildVoucherTypeDropdown(),
                  SizedBox(height: height * 0.02),

                  AppText(
                    text: 'Ledger (Optional)',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.012),
                  _buildLedgerSearchField(),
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
          constraints: BoxConstraints(maxWidth: isLandscape ? 720.0 : 600.0),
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
                  const SizedBox(height: 4),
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
                  _selectedLedgerId = null;
                  _selectedLedgerName = null;
                  _ledgerSearchController.clear();
                  _ledgerSuggestions = [];
                  _showLedgerSuggestions = false;
                });
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildVoucherTypeDropdown() {
    const voucherTypeOptions = ['All', 'PaymentVoucher', 'ReceiptVoucher'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedVoucherType,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: AppColors.mediumGrey),
          dropdownColor: AppColors.whiteColor,
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          items: voucherTypeOptions.map((type) {
            return DropdownMenuItem<String>(
              value: type,
              child: AppText(
                text: type,
                style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
              ),
            );
          }).toList(),
          onChanged: (String? value) {
            if (value != null) setState(() => _selectedVoucherType = value);
          },
        ),
      ),
    );
  }

  Widget _buildSaleTypeDropdown() {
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
            if (value != null) setState(() => _selectedSaleType = value);
          },
        ),
      ),
    );
  }

  Widget _buildCustomerSearchField() {
    return Column(
      key: _customerFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _customerSearchController,
            focusNode: _customerFocusNode,
            onChanged: (value) {
              _searchCustomer(value);
              if (value.isEmpty) {
                _selectedCustomerName = null;
                _selectedCustomerId = null;
              }
            },
            decoration: InputDecoration(
              hintText: 'Search customer by name or mobile',
              hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.mediumGrey,
                size: 20,
              ),
              suffixIcon: _customerSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _customerSearchController.clear();
                          _selectedCustomerName = null;
                          _selectedCustomerId = null;
                          _customerSuggestions = [];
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
            style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          ),
        ),
        if (_showSuggestions && _customerSuggestions.isNotEmpty)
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
              itemCount: _customerSuggestions.length,
              itemBuilder: (context, index) {
                final customer = _customerSuggestions[index];
                return InkWell(
                  onTap: () => _selectCustomer(customer),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: index < _customerSuggestions.length - 1
                          ? Border(
                              bottom: BorderSide(
                                color: AppColors.borderColor.withOpacity(0.5),
                              ),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: AppText(
                              text: (customer.name?.isNotEmpty == true)
                                  ? customer.name![0].toUpperCase()
                                  : '?',
                              style: appTextStyle(
                                13,
                                FontWeight.w700,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: customer.name ?? 'Unknown',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w600,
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

  Widget _buildLedgerSearchField() {
    return Column(
      key: _ledgerFieldKey,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: TextField(
            controller: _ledgerSearchController,
            focusNode: _ledgerFocusNode,
            onChanged: (value) {
              _searchLedger(value);
              if (value.isEmpty) {
                _selectedLedgerId = null;
                _selectedLedgerName = null;
              }
            },
            decoration: InputDecoration(
              hintText: _selectedBranchId == null
                  ? 'Select branch first'
                  : 'Search ledger by name/code',
              hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.mediumGrey,
                size: 20,
              ),
              suffixIcon: _ledgerSearchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          _ledgerSearchController.clear();
                          _selectedLedgerId = null;
                          _selectedLedgerName = null;
                          _ledgerSuggestions = [];
                          _showLedgerSuggestions = false;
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
            style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          ),
        ),
        if (_showLedgerSuggestions && _ledgerSuggestions.isNotEmpty)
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
              itemCount: _ledgerSuggestions.length,
              itemBuilder: (context, index) {
                final ledger = _ledgerSuggestions[index];
                return InkWell(
                  onTap: () => _selectLedger(ledger),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      border: index < _ledgerSuggestions.length - 1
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
                          text: ledger.title ?? 'Unknown',
                          style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                        ),
                        AppText(
                          text: '${ledger.ledgerCode ?? ''} ${ledger.accountGroupName != null ? '| ${ledger.accountGroupName}' : ''}',
                          style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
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
                        'customerId': _selectedCustomerId,
                        'customerName': _selectedCustomerName,
                        'branchId': _selectedBranchId,
                        'saleType': _selectedSaleType,
                        'voucherType': _selectedVoucherType,
                        'ledgerId': _selectedLedgerId,
                        'ledgerName': _selectedLedgerName,
                      });
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                disabledBackgroundColor:
                    AppColors.primaryBlueColor.withOpacity(0.4),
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
