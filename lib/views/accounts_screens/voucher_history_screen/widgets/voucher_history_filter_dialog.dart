import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VoucherHistoryFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final int? initialBranchId;
  final String initialVoucherType;
  final bool isInitial;

  const VoucherHistoryFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.initialBranchId,
    this.initialVoucherType = 'All',
    this.isInitial = false,
  });

  @override
  State<VoucherHistoryFilterDialog> createState() => _VoucherHistoryFilterDialogState();
}

class _VoucherHistoryFilterDialogState extends State<VoucherHistoryFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _selectedBranchId;
  String _selectedVoucherType = 'All';
  String _selectedQuickOption = '';

  static const List<String> _voucherTypes = [
    'All',
    'PaymentVoucher',
    'ReceiptVoucher',
  ];

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
    _selectedBranchId = widget.initialBranchId;
    _selectedVoucherType = widget.initialVoucherType;
    _selectedQuickOption = _inferQuickOption(_fromDate, _toDate);

    if (widget.isInitial && _fromDate == null && _toDate == null) {
      _selectQuickOption('Today');
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
    });
  }

  String _inferQuickOption(DateTime? from, DateTime? to) {
    if (from == null || to == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final fromDate = DateTime(from.year, from.month, from.day);
    final toDate = DateTime(to.year, to.month, to.day);

    if (fromDate == today && toDate == today) return 'Today';

    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    if (fromDate == startOfWeek && toDate == today) return 'This Week';

    final startOfMonth = DateTime(now.year, now.month, 1);
    if (fromDate == startOfMonth && toDate == today) return 'This Month';

    return '';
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
          _fromDate = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case 'This Month':
          _fromDate = DateTime(now.year, now.month, 1);
          _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
      }
    });
  }

  Future<void> _pickDate(bool isFromDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? (_fromDate ?? DateTime.now()) : (_toDate ?? DateTime.now()),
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

  void _apply() {
    Navigator.pop(context, {
      'fromDate': _fromDate,
      'toDate': _toDate,
      'branchId': _selectedBranchId,
      'voucherType': _selectedVoucherType,
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Spacer(),
                  AppText(
                    text: widget.isInitial
                        ? 'Select Date Range'
                        : 'Filter Voucher History',
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  if (!widget.isInitial)
                    TextButton(
                      onPressed: () => Navigator.pop(context, {'reset': true}),
                      child: AppText(
                        text: 'Reset',
                        style: appTextStyle(13, FontWeight.w600, Colors.redAccent),
                      ),
                    ),
                ],
              ),
              if (widget.isInitial) ...[
                SizedBox(height: height * 0.008),
                Center(
                  child: AppText(
                    text: 'Please select from and to date to view voucher history',
                    style: appTextStyle(
                      12,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              SizedBox(height: height * 0.02),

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
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  SizedBox(width: width * 0.03),
                  Expanded(
                    child: _buildDateField(
                      label: 'To',
                      date: _toDate,
                      onTap: () => _pickDate(false),
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.02),

              AppText(
                text: 'Branch',
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(height: height * 0.012),
              _buildBranchDropdown(),
              SizedBox(height: height * 0.02),

              AppText(
                text: 'Voucher Type',
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(height: height * 0.012),
              _buildVoucherTypeDropdown(),
              SizedBox(height: height * 0.025),
              SizedBox(
                width: size.width,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _apply,
                  child: AppText(
                    text: 'Apply',
                    style: appTextStyle(14, FontWeight.w700, Colors.white),
                  ),
                ),
              ),
            ],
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
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 16, color: AppColors.mediumGrey),
            const SizedBox(width: 8),
            Expanded(
              child: AppText(
                text: date != null ? DateFormat('dd/MM/yyyy').format(date) : label,
                style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickOptionChip(String text) {
    final isSelected = _selectedQuickOption == text;
    return GestureDetector(
      onTap: () => _selectQuickOption(text),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor
              : AppColors.primaryBlueColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : AppColors.primaryBlueColor.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: AppText(
          text: text,
          style: appTextStyle(
            12,
            FontWeight.w600,
            isSelected ? Colors.white : AppColors.primaryBlueColor,
          ),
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
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _selectedBranchId,
              hint: AppText(
                text: 'Select Branch',
                style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
              ),
              items: branches
                  .map(
                    (b) => DropdownMenuItem<int>(
                      value: b.id,
                      child: AppText(
                        text: b.branchName ?? 'Unknown',
                        style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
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

  Widget _buildVoucherTypeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _selectedVoucherType,
          items: _voucherTypes
              .map(
                (type) => DropdownMenuItem<String>(
                  value: type,
                  child: AppText(
                    text: type,
                    style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedVoucherType = value;
              });
            }
          },
        ),
      ),
    );
  }
}
