import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/controller/payment_voucher_controller.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/model/GetAllLedgerByFilter_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/plans_pricing_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/subscription_gate.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// Model class for entry data
class PaymentEntry {
  GetAllLedgerByFilter? ledger;
  final TextEditingController narrationController;
  final TextEditingController amountController;

  PaymentEntry()
      : narrationController = TextEditingController(),
        amountController = TextEditingController();

  void dispose() {
    narrationController.dispose();
    amountController.dispose();
  }

  Map<String, dynamic> toJson() {
    return {
      "ledgerId": ledger?.id ?? 0,
      "narration": narrationController.text,
      "amount": double.tryParse(amountController.text) ?? 0,
    };
  }
}

class PaymentVoucherScreen extends StatefulWidget {
  const PaymentVoucherScreen({super.key});

  @override
  State<PaymentVoucherScreen> createState() => _PaymentVoucherScreenState();
}

class _PaymentVoucherScreenState extends State<PaymentVoucherScreen> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Payment Details fields
  GetBranchResponseModel? _selectedBranch;
  DateTime _selectedDate = DateTime.now();
  final _remarksController = TextEditingController();
  String? _selectedPaymentMode; // Cash or Bank
  String _selectedLedgerType = "All"; // All, Customer, Vendor

  // Payment Entries
  final List<PaymentEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    // Add first entry by default
    _entries.add(PaymentEntry());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    for (var entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  Future<void> _loadBranches() async {
    final branchController = Provider.of<BranchController>(context, listen: false);
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    // Auto-select first branch
    if (branchController.branches.isNotEmpty && _selectedBranch == null) {
      setState(() {
        _selectedBranch = branchController.branches.first;
      });
      _loadLedgers();
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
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
        _selectedDate = picked;
      });
    }
  }

  bool _validateForm() {
    if (_selectedBranch == null) {
      NotifySnackBar.show("Please select a branch", SnackBarType.Fail);
      return false;
    }
    if (_selectedPaymentMode == null) {
      NotifySnackBar.show("Please select a payment mode", SnackBarType.Fail);
      return false;
    }
    for (int i = 0; i < _entries.length; i++) {
      if (_entries[i].ledger == null) {
        NotifySnackBar.show("Please select ledger for entry ${i + 1}", SnackBarType.Fail);
        return false;
      }
      if (_entries[i].amountController.text.isEmpty) {
        NotifySnackBar.show("Please enter amount for entry ${i + 1}", SnackBarType.Fail);
        return false;
      }
      final amount = double.tryParse(_entries[i].amountController.text);
      if (amount == null || amount <= 0) {
        NotifySnackBar.show("Please enter valid amount for entry ${i + 1}", SnackBarType.Fail);
        return false;
      }
    }
    return true;
  }

  Future<void> _loadLedgers() async {
    if (_selectedBranch?.id != null) {
      final controller = Provider.of<PaymentVoucherController>(context, listen: false);
      await controller.fetchAllLedgerByFilter(
        context: context,
        branchId: _selectedBranch!.id!,
        type: _selectedLedgerType,
      );
      // Clear selected ledgers in entries when filter changes
      for (var entry in _entries) {
        entry.ledger = null;
      }
      setState(() {});
    }
  }

  void _addEntry() {
    // Validate last entry before adding new one
    final lastEntry = _entries.last;
    if (lastEntry.ledger == null || lastEntry.amountController.text.isEmpty) {
      NotifySnackBar.show("Please complete entry ${_entries.length} before adding new entry", SnackBarType.Fail);
      return;
    }
    final amount = double.tryParse(lastEntry.amountController.text);
    if (amount == null || amount <= 0) {
      NotifySnackBar.show("Please enter valid amount for entry ${_entries.length}", SnackBarType.Fail);
      return;
    }
    setState(() {
      _entries.add(PaymentEntry());
    });
  }

  void _removeEntry(int index) {
    if (_entries.length > 1) {
      setState(() {
        _entries[index].dispose();
        _entries.removeAt(index);
      });
    } else {
      NotifySnackBar.show("At least one entry is required", SnackBarType.Fail);
    }
  }



  Future<void> _savePayment() async {
    if (!_validateForm()) return;

    // Check branch-level subscription before saving (skip on iOS)
    if (!Platform.isIOS) {
      final planController = Provider.of<PlanController>(context, listen: false);
      final subscriptionResult = await planController.checkSubscription(context: context);

      if (subscriptionResult != null && subscriptionResult.branchSubscriptions != null) {
        final branchSub = subscriptionResult.branchSubscriptions!.firstWhere(
          (b) => b.branchId == _selectedBranch!.id,
          orElse: () => subscriptionResult.branchSubscriptions!.first,
        );

        if (branchSub.hasActiveSubscription != true) {
          if (!mounted) return;
          _showBranchSubscriptionDialog(branchSub.branchName ?? _selectedBranch!.branchName ?? 'this branch');
          return;
        }
      }
    }

    // Log all data
    _logPhase1Data();
    log("========== PAYMENT VOUCHER - ENTRIES ==========");
    for (int i = 0; i < _entries.length; i++) {
      log("Entry ${i + 1}:");
      log("  Ledger ID: ${_entries[i].ledger?.id}");
      log("  Ledger Title: ${_entries[i].ledger?.title}");
      log("  Narration: ${_entries[i].narrationController.text}");
      log("  Amount: ${_entries[i].amountController.text}");
    }
    log("=======================================================");

    // Call API
    final controller = Provider.of<PaymentVoucherController>(context, listen: false);
    final success = await controller.createPaymentVoucher(
      context: context,
      branchId: _selectedBranch!.id!,
      voucherDate: _selectedDate,
      paymentMethod: _selectedPaymentMode!,
      transactionType: "Debit",
      remarks: _remarksController.text.isNotEmpty ? _remarksController.text : null,
      entries: _entries.map((e) => e.toJson()).toList(),
    );

    if (success) {
      _resetForm();
      // Re-fetch ledger filter to get updated balanceAmount/excessAmount
      if (_selectedBranch?.id != null) {
        await controller.fetchAllLedgerByFilter(
          context: context,
          branchId: _selectedBranch!.id!,
          type: _selectedLedgerType,
        );
      }
    }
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

  void _resetForm() {
    setState(() {
      _selectedDate = DateTime.now();
      _remarksController.clear();
      _selectedPaymentMode = null;
      _selectedLedgerType = "All";

      for (var entry in _entries) {
        entry.dispose();
      }
      _entries.clear();
      _entries.add(PaymentEntry());
    });
  }

  void _logPhase1Data() {
    log("========== PAYMENT VOUCHER - PHASE 1 DATA ==========");
    log("Branch Name: ${_selectedBranch?.branchName}");
    log("Branch id: ${_selectedBranch?.id}");
    log("Voucher Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}");
    log("Remarks: ${_remarksController.text}");
    log("Payment Mode: $_selectedPaymentMode");
    log("====================================================");
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    var height = mediaQuery.size.height;
    var width = mediaQuery.size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Payment Voucher",
        showBackButton: true,
        callback: () {
          Navigator.pop(context);
        },
      ),
      body: isTablet && isLandscape
          ? _buildTabletLandscapeLayout(width, height)
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPaymentDetails(width, height),
                  SizedBox(height: height * 0.02),
                  _buildPaymentEntries(width, height),
                  SizedBox(height: height * 0.02),
                ],
              ),
            ),
      bottomNavigationBar: isTablet && isLandscape
          ? null
          : _buildBottomButton(width, height),
    );
  }

  Widget _buildTabletLandscapeLayout(double width, double height) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left panel: Payment Details
        Expanded(
          flex: 45,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _buildPaymentDetails(width, height, isTablet: true),
          ),
        ),
        VerticalDivider(width: 1, thickness: 1, color: Colors.grey[200]),
        // Right panel: Payment Entries + Save button
        Expanded(
          flex: 55,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildPaymentEntries(width, height, isTablet: true),
                ),
              ),
              _buildBottomButton(width, height, isTablet: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetails(double width, double height, {bool isTablet = false}) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 20 : width * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Branch Dropdown (hide if only 1 branch)
            Consumer<BranchController>(
              builder: (context, branchController, _) {
                if (branchController.branches.length <= 1) {
                  return const SizedBox.shrink();
                }
                return Column(
                  children: [
                    CustomDropdownWidget<GetBranchResponseModel>(
                      value: _selectedBranch,
                      items: branchController.branches,
                      labelText: "Branch",
                      hintText: "Select Branch",
                      isRequired: true,
                      itemDisplayName: (branch) => branch.branchName ?? "Unknown",
                      onChanged: (branch) {
                        setState(() {
                          _selectedBranch = branch;
                        });
                        // Load ledgers when branch is selected
                        _loadLedgers();
                      },
                    ),
                    SizedBox(height: height * 0.02),
                  ],
                );
              },
            ),

            // Date Selection
            GestureDetector(
              onTap: _selectDate,
              child: AbsorbPointer(
                child: TextFormField(
                  decoration: InputDecoration(
                    label: RichText(
                      text: TextSpan(
                        text: "Voucher Date",
                        style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
                        children: const [
                          TextSpan(
                            text: " *",
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintText: DateFormat('dd/MM/yyyy').format(_selectedDate),
                    hintStyle: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                    suffixIcon: Icon(
                      Icons.calendar_month_outlined,
                      color: AppColors.primaryBlueColor,
                      size: 20,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ),
            SizedBox(height: height * 0.02),

            // Remarks
            TextFormField(
              controller: _remarksController,
              maxLines: 1,
              decoration: InputDecoration(
                label: AppText(
                  text: "Remarks",
                  style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: "Enter remarks (optional)",
                hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            SizedBox(height: height * 0.025),

            // Payment Mode
            AppText(
              text: "Payment Mode",
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            SizedBox(height: height * 0.012),
            Row(
              children: [
                Expanded(
                  child: _buildSelectionButton(
                    title: "Cash",
                    icon: AppAssets.cashIcon,
                    isSelected: _selectedPaymentMode == "Cash",
                    onTap: () {
                      setState(() {
                        _selectedPaymentMode = "Cash";
                      });
                    },
                  ),
                ),
                SizedBox(width: width * 0.03),
                Expanded(
                  child: _buildSelectionButton(
                    title: "Bank",
                    icon: AppAssets.bankIcon,
                    isSelected: _selectedPaymentMode == "Bank",
                    onTap: () {
                      setState(() {
                        _selectedPaymentMode = "Bank";
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentEntries(double width, double height, {bool isTablet = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        AppText(
          text: "Payment Entries",
          style: appTextStyle(isTablet ? 18 : 16, FontWeight.w700, AppColors.primaryTextColor),
        ),
        SizedBox(height: isTablet ? 16 : height * 0.015),

        // Ledger Type Filter Dropdown
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedLedgerType,
              isExpanded: true,
              dropdownColor: AppColors.whiteColor,
              icon: Icon(Icons.keyboard_arrow_down, color: AppColors.primaryBlueColor),
              style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
              items: ["All", "Customer", "Vendor"].map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: AppText(
                    text: type,
                    style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedLedgerType = value;
                  });
                  _loadLedgers();
                }
              },
            ),
          ),
        ),
        SizedBox(height: height * 0.02),

        // Entries List
        ...List.generate(_entries.length, (index) {
          return _buildEntryCard(index, width, height, isTablet: isTablet);
        }),
      ],
    );
  }

  double _calculateTotalAmount() {
    double total = 0;
    for (var entry in _entries) {
      total += double.tryParse(entry.amountController.text) ?? 0;
    }
    return total;
  }

  Widget _buildEntryCard(int index, double width, double height, {bool isTablet = false}) {
    return Container(
      margin: EdgeInsets.only(bottom: isTablet ? 16 : height * 0.015),
      padding: EdgeInsets.all(isTablet ? 20 : width * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Entry Header with delete button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Entry ${index + 1}",
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryBlueColor),
              ),
              if (_entries.length > 1)
                GestureDetector(
                  onTap: () => _removeEntry(index),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                  ),
                ),
            ],
          ),
          SizedBox(height: height * 0.015),

          // Ledger Dropdown (Searchable)
          Consumer<PaymentVoucherController>(  
            builder: (context, controller, _) {
              return DropdownSearch<GetAllLedgerByFilter>(
                selectedItem: _entries[index].ledger,
                items: (filter, infiniteScrollProps) => controller.getAllLedgerByFilter,
                compareFn: (item1, item2) => item1.id == item2.id,
                itemAsString: (ledger) => "${ledger.title ?? 'Unknown'} (${ledger.ledgerCode ?? ''})",
                filterFn: (ledger, filter) {
                  final searchLower = filter.toLowerCase();
                  final title = (ledger.title ?? '').toLowerCase();
                  final code = (ledger.ledgerCode ?? '').toLowerCase();
                  return title.contains(searchLower) || code.contains(searchLower);
                },
                onChanged: (ledger) {
                  setState(() {
                    _entries[index].ledger = ledger;
                  });
                },
                popupProps: PopupProps.menu(
                  showSearchBox: true,
                  searchFieldProps: TextFieldProps(
                    decoration: InputDecoration(
                      hintText: "Search ledger...",
                      hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                      prefixIcon: Icon(Icons.search, color: AppColors.mediumGrey, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  menuProps: MenuProps(
                    borderRadius: BorderRadius.circular(12),
                    elevation: 4,
                    backgroundColor: Colors.white,
                  ),
                  itemBuilder: (context, ledger, isSelected, isHighlighted) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primaryBlueColor.withOpacity(0.1) : Colors.white,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: ledger.title ?? 'Unknown',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              isSelected ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AppText(
                            text: "Code: ${ledger.ledgerCode ?? 'N/A'}",
                            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                          ),
                        ],
                      ),
                    );
                  },
                  constraints: BoxConstraints(maxHeight: 300),
                ),
                decoratorProps: DropDownDecoratorProps(
                  decoration: InputDecoration(
                    label: RichText(
                      text: TextSpan(
                        text: "Ledger",
                        style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
                        children: const [
                          TextSpan(
                            text: " *",
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintText: "Select Ledger",
                    hintStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              );
            },
          ),
          SizedBox(height: isTablet ? 16 : height * 0.015),

          // Narration + Amount (side-by-side on tablet, stacked on mobile)
          if (isTablet)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 55,
                  child: _buildNarrationField(index),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 45,
                  child: _buildAmountField(index),
                ),
              ],
            )
          else ...[
            _buildNarrationField(index),
            SizedBox(height: height * 0.015),
            _buildAmountField(index),
          ],
          // Balance & Excess Amount display
          if (_entries[index].ledger != null) ...[
            SizedBox(height: height * 0.012),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[200]!, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: "Balance Amount",
                          style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          text: "₹${_entries[index].ledger?.balanceAmount ?? 0}",
                          style: appTextStyle(14, FontWeight.w700, Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText(
                          text: "Excess Amount",
                          style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          text: "₹${_entries[index].ledger?.excessAmount ?? 0}",
                          style: appTextStyle(14, FontWeight.w700, Colors.green),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Add Entry button at bottom right (only on last entry)
          if (index == _entries.length - 1) ...[
            SizedBox(height: height * 0.012),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _addEntry,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, color: Colors.white, size: 18),
                      const SizedBox(width: 4),
                      AppText(
                        text: "Add Entry",
                        style: appTextStyle(12, FontWeight.w600, Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNarrationField(int index) {
    return TextFormField(
      controller: _entries[index].narrationController,
      decoration: InputDecoration(
        label: AppText(
          text: "Narration",
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: "Enter narration (optional)",
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildAmountField(int index) {
    return TextFormField(
      controller: _entries[index].amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (value) {
        setState(() {}); // Refresh total
      },
      decoration: InputDecoration(
        label: RichText(
          text: TextSpan(
            text: "Amount",
            style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
            children: const [
              TextSpan(
                text: " *",
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: "0.00",
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        prefixText: "₹ ",
        prefixStyle: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildSelectionButton({
    required String title,
    required String icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlueColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          color: isSelected ? AppColors.primaryBlueColor.withOpacity(0.05) : Colors.white,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              icon,
              height: 20,
              color: isSelected ? AppColors.primaryBlueColor : AppColors.mediumGrey,
            ),
            const SizedBox(width: 8),
            AppText(
              text: title,
              style: appTextStyle(
                13,
                FontWeight.w600,
                isSelected ? AppColors.primaryBlueColor : AppColors.mediumGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton(double width, double height, {bool isTablet = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : width * 0.04,
        vertical: isTablet ? 16 : height * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: _savePayment,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  text: "Save Payment  ₹${_calculateTotalAmount().toStringAsFixed(2)}",
                  style: appTextStyle(16, FontWeight.w600, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
