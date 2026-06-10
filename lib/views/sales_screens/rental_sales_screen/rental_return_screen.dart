import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_return_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/model/rental_return_model.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RentalReturnScreen extends StatefulWidget {
  final String? referenceNo;
  final int? branchId;

  const RentalReturnScreen({
    super.key,
    this.referenceNo,
    this.branchId,
  });

  @override
  State<RentalReturnScreen> createState() => _RentalReturnScreenState();
}

class _RentalReturnScreenState extends State<RentalReturnScreen> {
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _voucherController = TextEditingController();
  DateTime? _selectedReturnDate;
  TimeOfDay? _selectedReturnTime;
  bool _showAdvanceDetails = false;
  String _selectedStatus = 'pending';
  String? _selectedPaymentMethod;
  List<Map<String, dynamic>> _splitPayments = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<RentalReturnController>();
      controller.resetData();
      // Set default branch from branch controller
      final branchController = context.read<BranchController>();
      if (widget.branchId != null) {
        controller.setSelectedBranchId(widget.branchId);
        context.read<PaymentServicesController>().fetchPaymentServices(
              context: context,
              branchId: widget.branchId!,
              showLoader: false,
            );
      } else if (branchController.branches.isNotEmpty) {
        controller.setSelectedBranchId(branchController.branches.first.id);
        // Fetch payment services for the branch
        context.read<PaymentServicesController>().fetchPaymentServices(
              context: context,
              branchId: branchController.branches.first.id,
              showLoader: false,
            );
      }

      // Auto-fetch if referenceNo is provided (from invoice tap)
      if (widget.referenceNo != null && widget.referenceNo!.isNotEmpty) {
        _referenceController.text = widget.referenceNo!;
        _autoFetchRental();
      }
    });
  }

  Future<void> _autoFetchRental() async {
    final controller = context.read<RentalReturnController>();
    await controller.fetchRentalByReference(
      context: context,
      referenceNo: widget.referenceNo!,
    );
    if (controller.rentalDetail != null) {
      final detail = controller.rentalDetail!;
      setState(() {
        _selectedStatus = detail.status ?? 'pending';
        _showAdvanceDetails = false;

        if (detail.returnDate != null && detail.returnDate!.isNotEmpty) {
          try {
            _selectedReturnDate = DateTime.parse(detail.returnDate!);
          } catch (_) {
            _selectedReturnDate = null;
          }
        } else {
          _selectedReturnDate = null;
        }

        if (detail.returnTime != null && detail.returnTime!.isNotEmpty) {
          try {
            final parts = detail.returnTime!.split(':');
            _selectedReturnTime = TimeOfDay(
              hour: int.parse(parts[0]),
              minute: int.parse(parts[1]),
            );
          } catch (_) {
            _selectedReturnTime = null;
          }
        } else {
          _selectedReturnTime = null;
        }

        if (detail.discountAmount != null && detail.discountAmount! > 0) {
          _discountController.text = detail.discountAmount!.toStringAsFixed(
              detail.discountAmount! == detail.discountAmount!.roundToDouble() ? 0 : 2);
        } else {
          _discountController.clear();
        }

        if (detail.paymentMethod != null && detail.paymentMethod!.isNotEmpty) {
          _selectedPaymentMethod = detail.paymentMethod;
        } else {
          _selectedPaymentMethod = null;
        }

        if (detail.paymentDetails != null &&
            detail.paymentDetails!.isNotEmpty) {
          _splitPayments = detail.paymentDetails!
              .map((p) => <String, dynamic>{
                    'paymentMethod': p.paymentMethod ?? '',
                    'amount': p.amount ?? 0,
                  })
              .toList();
        } else {
          _splitPayments = [];
        }

        if (detail.excessAmountVoucher != null && detail.excessAmountVoucher!.isNotEmpty) {
          _voucherController.text = detail.excessAmountVoucher!;
        } else {
          _voucherController.clear();
        }
      });
    }
  }

  @override
  void dispose() {
    _referenceController.dispose();
    _discountController.dispose();
    _voucherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: false,
        title: 'Rental Return',
        showBackButton: true,
        actions: [
          // Branch Selector
          Consumer2<BranchController, RentalReturnController>(
            builder: (context, branchController, returnController, child) {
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
                    value: returnController.selectedBranchId,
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
                            const Icon(Icons.store_rounded,
                                size: 16, color: AppColors.primaryBlueColor),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: const TextStyle(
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
                      returnController.setSelectedBranchId(value);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<RentalReturnController>(
        builder: (context, returnCtrl, _) {
          final gsController = Provider.of<GeneralSettingsController>(context, listen: false);
          final branchSettings = gsController.getGeneralSettings
              .where((s) => s.branchId == returnCtrl.selectedBranchId)
              .toList();
          final isRentalMode = branchSettings.isNotEmpty
              ? (branchSettings.first.rentalMode ?? false)
              : false;

          if (!isRentalMode && returnCtrl.selectedBranchId != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.block_rounded,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    AppText(
                      text: 'Rental Mode is turned off',
                      style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                    const SizedBox(height: 8),
                    AppText(
                      text: 'Please turn on Rental Mode in General Settings to use Rental Return.',
                      style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
        children: [
          // ── Search Bar ──
          _buildSearchBar(),
          // ── Content ──
          Expanded(
            child: Consumer<RentalReturnController>(
              builder: (context, controller, child) {
                if (controller.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final detail = controller.rentalDetail;
                if (detail == null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_rounded,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        AppText(
                          text: 'Enter a reference number to search',
                          style: appTextStyle(
                              14, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  );
                }

                return _buildDetailView(detail);
              },
            ),
          ),
        ],
      );
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: TextField(
                controller: _referenceController,
                style: appTextStyle(
                    14, FontWeight.w500, AppColors.primaryTextColor),
                decoration: InputDecoration(
                  hintText: 'Enter Reference Number',
                  hintStyle:
                      appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                  prefixIcon: Icon(Icons.receipt_long_outlined,
                      size: 20, color: AppColors.mediumGrey),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _onApply(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _onApply,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Apply',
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
    );
  }

  void _onApply() async {
    FocusScope.of(context).unfocus();
    final controller = context.read<RentalReturnController>();
    await controller.fetchRentalByReference(
      context: context,
      referenceNo: _referenceController.text,
    );
    if (controller.rentalDetail != null) {
      final detail = controller.rentalDetail!;
      setState(() {
        _selectedStatus = detail.status ?? 'pending';
        _showAdvanceDetails = false;

        // Populate return date from API
        if (detail.returnDate != null && detail.returnDate!.isNotEmpty) {
          try {
            _selectedReturnDate = DateTime.parse(detail.returnDate!);
          } catch (_) {
            _selectedReturnDate = null;
          }
        } else {
          _selectedReturnDate = null;
        }

        // Populate return time from API
        if (detail.returnTime != null && detail.returnTime!.isNotEmpty) {
          try {
            final parts = detail.returnTime!.split(':');
            _selectedReturnTime = TimeOfDay(
              hour: int.parse(parts[0]),
              minute: int.parse(parts[1]),
            );
          } catch (_) {
            _selectedReturnTime = null;
          }
        } else {
          _selectedReturnTime = null;
        }

        // Populate discount
        if (detail.discountAmount != null && detail.discountAmount! > 0) {
          _discountController.text = detail.discountAmount!.toStringAsFixed(
              detail.discountAmount! == detail.discountAmount!.roundToDouble() ? 0 : 2);
        } else {
          _discountController.clear();
        }

        // Populate payment method from API
        if (detail.paymentMethod != null && detail.paymentMethod!.isNotEmpty) {
          _selectedPaymentMethod = detail.paymentMethod;
        } else {
          _selectedPaymentMethod = null;
        }

        // Populate payment details from API
        if (detail.paymentDetails != null &&
            detail.paymentDetails!.isNotEmpty) {
          _splitPayments = detail.paymentDetails!
              .map((p) => <String, dynamic>{
                    'paymentMethod': p.paymentMethod ?? '',
                    'amount': p.amount ?? 0,
                  })
              .toList();
        } else {
          _splitPayments = [];
        }

        // Populate voucher from API
        if (detail.excessAmountVoucher != null && detail.excessAmountVoucher!.isNotEmpty) {
          _voucherController.text = detail.excessAmountVoucher!;
        } else {
          _voucherController.clear();
        }
      });
    }
  }

  Widget _buildDetailView(RentalReturnDetail detail) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Card ──
          _buildHeaderCard(detail),
          const SizedBox(height: 14),
          // ── Return Date & Time + Discount ──
          _buildReturnInputSection(detail),
          const SizedBox(height: 14),
          // ── Payment Info Card ──
          _buildPaymentCard(detail),
          const SizedBox(height: 14),
          // ── Items Section ──
          _buildItemsSection(detail),
          const SizedBox(height: 14),
          // ── Payment Method (only when balance due) ──
          _buildPaymentMethodSection(detail),
          const SizedBox(height: 14),
          // ── Excess Amount Voucher (only when excess) ──
          _buildExcessAmountSection(detail),
          const SizedBox(height: 14),
          // ── Status ──
          _buildStatusBar(detail),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(RentalReturnDetail detail) {
    final statusColor = _getStatusColor(detail.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Reference + Status
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.receipt_long_outlined,
                        size: 18, color: AppColors.primaryBlueColor),
                    const SizedBox(width: 8),
                    AppText(
                      text: detail.referenceNo ?? '-',
                      style: appTextStyle(
                          16, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppText(
                  text: (detail.status ?? '-').toUpperCase(),
                  style: appTextStyle(10, FontWeight.w700, statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          // Info rows
          _buildInfoRow('Customer', detail.customerName ?? '-'),
          const SizedBox(height: 8),
          _buildInfoRow('Bill Date', _formatDate(detail.billDate)),
        ],
      ),
    );
  }

  Widget _buildReturnInputSection(RentalReturnDetail detail) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Return Date Picker ──
          GestureDetector(
            onTap: () => _pickReturnDate(detail),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded,
                      size: 18, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppText(
                      text: _selectedReturnDate != null
                          ? DateFormat('dd/MM/yyyy').format(_selectedReturnDate!)
                          : 'Select Return Date',
                      style: appTextStyle(
                          13,
                          FontWeight.w600,
                          _selectedReturnDate != null
                              ? AppColors.primaryTextColor
                              : AppColors.mediumGrey),
                    ),
                  ),
                  Icon(Icons.arrow_drop_down_rounded,
                      size: 22, color: AppColors.mediumGrey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // ── Return Time Picker ──
          GestureDetector(
            onTap: () => _pickReturnTime(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time_rounded,
                      size: 18, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppText(
                      text: _selectedReturnTime != null
                          ? _selectedReturnTime!.format(context)
                          : 'Select Return Time',
                      style: appTextStyle(
                          13,
                          FontWeight.w600,
                          _selectedReturnTime != null
                              ? AppColors.primaryTextColor
                              : AppColors.mediumGrey),
                    ),
                  ),
                  Icon(Icons.arrow_drop_down_rounded,
                      size: 22, color: AppColors.mediumGrey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // ── Discount Amount ──
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: TextField(
              controller: _discountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
              decoration: InputDecoration(
                hintText: 'Discount Amount (e.g. 20)',
                hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                prefixIcon: Icon(Icons.discount_outlined,
                    size: 18, color: AppColors.primaryBlueColor),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(RentalReturnDetail detail) {
    // Calculate duration using date + time
    String durationText = '-';
    double totalRentalAmount = detail.total ?? 0;

    if (detail.billDate != null && _selectedReturnDate != null && _selectedReturnTime != null) {
      final billDate = DateTime.parse(detail.billDate!);
      final returnDateTime = DateTime(
        _selectedReturnDate!.year,
        _selectedReturnDate!.month,
        _selectedReturnDate!.day,
        _selectedReturnTime!.hour,
        _selectedReturnTime!.minute,
      );
      final difference = returnDateTime.difference(billDate);
      final totalHours = difference.inHours;
      final days = totalHours ~/ 24;
      final hours = totalHours % 24;

      if (days > 0 && hours > 0) {
        durationText = '$days days $hours hrs';
      } else if (days > 0) {
        durationText = '$days days';
      } else {
        durationText = '$totalHours hrs';
      }

      // Rental calculation: rate per hour * total hours
      final ratePerHour = (detail.total ?? 0) / 24;
      totalRentalAmount = ratePerHour * (totalHours > 0 ? totalHours : 1);
    }

    // Apply discount
    final discountAmount = double.tryParse(_discountController.text) ?? 0;
    final afterDiscount = totalRentalAmount - discountAmount;
    final advanceAmount = detail.advancePaymentAmount ?? 0;
    final balanceOrExcess = afterDiscount - advanceAmount;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: 'Payment Details',
            style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const SizedBox(height: 14),

          // ── Duration ──
          _buildInfoRow('Duration', durationText),
          const SizedBox(height: 10),

          // ── Total Rental Amount ──
          _buildInfoRow('Total Rental Amount',
              '₹${_formatAmount(totalRentalAmount)}'),
          const SizedBox(height: 10),

          // ── Discount ──
          _buildInfoRow('Discount',
              discountAmount > 0 ? '- ₹${_formatAmount(discountAmount)}' : '₹0'),
          const SizedBox(height: 10),

          // ── After Discount ──
          _buildInfoRow('Net Amount', '₹${_formatAmount(afterDiscount)}'),
          const SizedBox(height: 10),

          // ── Advance Amount with eye icon ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 120,
                child: AppText(
                  text: 'Advance Amount',
                  style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    AppText(
                      text: '₹${_formatAmount(advanceAmount)}',
                      style: appTextStyle(
                          12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showAdvanceDetails = !_showAdvanceDetails;
                        });
                      },
                      child: Icon(
                        _showAdvanceDetails
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        size: 16,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Advance Payment Details (shown on eye tap) ──
          if (_showAdvanceDetails &&
              detail.advancePaymentDetails != null &&
              detail.advancePaymentDetails!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              margin: const EdgeInsets.only(left: 120),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                children: detail.advancePaymentDetails!.map((p) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: p.paymentMethod ?? '-',
                          style: appTextStyle(
                              11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                        AppText(
                          text: '₹${_formatAmount(p.amount)}',
                          style: appTextStyle(
                              11, FontWeight.w600, AppColors.primaryTextColor),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // ── Balance / Excess ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 120,
                child: AppText(
                  text: balanceOrExcess >= 0 ? 'Balance Due' : 'Excess Amount',
                  style: appTextStyle(12, FontWeight.w600,
                      balanceOrExcess >= 0 ? Colors.red : Colors.green),
                ),
              ),
              Expanded(
                child: AppText(
                  text: '₹${_formatAmount(balanceOrExcess.abs())}',
                  style: appTextStyle(14, FontWeight.w700,
                      balanceOrExcess >= 0 ? Colors.red : Colors.green),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickReturnDate(RentalReturnDetail detail) async {
    final now = DateTime.now();
    DateTime initialDate = _selectedReturnDate ?? now;
    DateTime firstDate = DateTime(2020);
    if (detail.billDate != null) {
      firstDate = DateTime.parse(detail.billDate!);
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        _selectedReturnDate = picked;
      });
    }
  }

  Future<void> _pickReturnTime() async {
    final initialTime = _selectedReturnTime ?? TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      setState(() {
        _selectedReturnTime = picked;
      });
    }
  }

  Widget _buildItemsSection(RentalReturnDetail detail) {
    final items = detail.items ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppText(
                text: 'Items',
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AppText(
                  text: '${items.length} items',
                  style: appTextStyle(
                      11, FontWeight.w600, AppColors.primaryBlueColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Item list
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            return Column(
              children: [
                if (index > 0)
                  Divider(height: 1, color: Colors.grey.shade200),
                _buildItemCard(item),
              ],
            );
          }),
        ],
      ),
    );
  }

  double _calculateBalanceDue(RentalReturnDetail detail) {
    double totalRentalAmount = detail.total ?? 0;
    if (detail.billDate != null && _selectedReturnDate != null && _selectedReturnTime != null) {
      final billDate = DateTime.parse(detail.billDate!);
      final returnDateTime = DateTime(
        _selectedReturnDate!.year,
        _selectedReturnDate!.month,
        _selectedReturnDate!.day,
        _selectedReturnTime!.hour,
        _selectedReturnTime!.minute,
      );
      final difference = returnDateTime.difference(billDate);
      final totalHours = difference.inHours;
      final days = totalHours ~/ 24;
      final hours = totalHours % 24;
      // Rental calculation: rate per hour * total hours
      final ratePerHour = (detail.total ?? 0) / 24;
      totalRentalAmount = ratePerHour * (totalHours > 0 ? totalHours : 1);
    }
    final discountAmount = double.tryParse(_discountController.text) ?? 0;
    final afterDiscount = totalRentalAmount - discountAmount;
    final advanceAmount = detail.advancePaymentAmount ?? 0;
    return afterDiscount - advanceAmount;
  }

  Widget _buildPaymentMethodSection(RentalReturnDetail detail) {
    final balanceOrExcess = _calculateBalanceDue(detail);

    // Only show payment method when there's a balance due
    if (balanceOrExcess <= 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.credit_card_rounded,
                    size: 22, color: Colors.green.shade600),
              ),
              const SizedBox(width: 12),
              AppText(
                text: 'Remaining Payment Method',
                style: appTextStyle(
                    16, FontWeight.w700, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (paymentController.cash)
                        _buildPaymentChip(
                          title: 'Cash',
                          icon: Icons.money_rounded,
                          isSelected: _selectedPaymentMethod == 'Cash',
                          onTap: () => setState(() {
                            _selectedPaymentMethod = 'Cash';
                            _splitPayments = [
                              {'paymentMethod': 'Cash', 'amount': balanceOrExcess}
                            ];
                          }),
                        ),
                      if (paymentController.card)
                        _buildPaymentChip(
                          title: 'Card',
                          icon: Icons.credit_card_rounded,
                          isSelected: _selectedPaymentMethod == 'Card',
                          onTap: () => setState(() {
                            _selectedPaymentMethod = 'Card';
                            _splitPayments = [
                              {'paymentMethod': 'Card', 'amount': balanceOrExcess}
                            ];
                          }),
                        ),
                      if (paymentController.upi)
                        _buildPaymentChip(
                          title: 'UPI',
                          icon: Icons.qr_code_rounded,
                          isSelected: _selectedPaymentMethod == 'UPI',
                          onTap: () => setState(() {
                            _selectedPaymentMethod = 'UPI';
                            _splitPayments = [
                              {'paymentMethod': 'UPI', 'amount': balanceOrExcess}
                            ];
                          }),
                        ),
                      if (paymentController.credit)
                        _buildPaymentChip(
                          title: 'Credit',
                          icon: Icons.account_balance_wallet_rounded,
                          isSelected: _selectedPaymentMethod == 'Credit',
                          onTap: () => setState(() {
                            _selectedPaymentMethod = 'Credit';
                            _splitPayments = [
                              {'paymentMethod': 'Credit', 'amount': balanceOrExcess}
                            ];
                          }),
                        ),
                      if (paymentController.split)
                        _buildPaymentChip(
                          title: 'Split',
                          icon: Icons.call_split_rounded,
                          isSelected: _selectedPaymentMethod == 'Split Payment',
                          onTap: () {
                            setState(() {
                              _selectedPaymentMethod = 'Split Payment';
                            });
                            _showSplitPaymentDialog(balanceOrExcess);
                          },
                        ),
                    ],
                  ),
                  // Show payment details summary
                  if (_selectedPaymentMethod != null &&
                      _splitPayments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: _splitPayments.map((p) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                AppText(
                                  text: p['paymentMethod'] as String,
                                  style: appTextStyle(
                                      12, FontWeight.w500, AppColors.mediumGrey),
                                ),
                                AppText(
                                  text: '₹${_formatAmount((p['amount'] as num).toDouble())}',
                                  style: appTextStyle(
                                      12, FontWeight.w600, AppColors.primaryTextColor),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentChip({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? null
              : Border.all(color: Colors.grey.shade200, width: 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20,
                color: isSelected ? Colors.white : Colors.grey.shade500),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSplitPaymentDialog(double totalAmount) {
    final amountController = TextEditingController();
    String selectedMethod = 'Cash';
    List<Map<String, dynamic>> tempPayments = List.from(_splitPayments);

    final paymentController = Provider.of<PaymentServicesController>(
      context, listen: false);

    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add('Cash');
    if (paymentController.card) availableMethods.add('Card');
    if (paymentController.upi) availableMethods.add('UPI');
    if (paymentController.credit) availableMethods.add('Credit');
    if (availableMethods.isNotEmpty) selectedMethod = availableMethods.first;

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final paidAmount = tempPayments.fold<double>(
                0, (sum, p) => sum + (p['amount'] as num).toDouble());
            final remainingAmount = totalAmount - paidAmount;

            return Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(20),
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(Icons.call_split_rounded,
                            color: AppColors.primaryBlueColor),
                        const SizedBox(width: 8),
                        AppText(
                          text: 'Split Payment',
                          style: appTextStyle(16, FontWeight.w700,
                              AppColors.primaryTextColor),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.close, size: 22),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AppText(
                      text: 'Total: ₹${_formatAmount(totalAmount)} | Remaining: ₹${_formatAmount(remainingAmount)}',
                      style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                    ),
                    const SizedBox(height: 16),

                    // Method selector
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableMethods.map((method) {
                        final isMethodSelected = selectedMethod == method;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedMethod = method),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isMethodSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              method,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isMethodSelected
                                    ? Colors.white
                                    : Colors.grey.shade700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),

                    // Amount input + Add button
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              hintText: 'Amount',
                              hintStyle: appTextStyle(
                                  13, FontWeight.w400, AppColors.mediumGrey),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            final amount =
                                double.tryParse(amountController.text);
                            if (amount == null || amount <= 0) return;
                            if (amount > remainingAmount + 0.01) return;
                            setDialogState(() {
                              tempPayments.add({
                                'paymentMethod': selectedMethod,
                                'amount': amount,
                              });
                              amountController.clear();
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Added payments list
                    if (tempPayments.isNotEmpty) ...[
                      Container(
                        constraints: const BoxConstraints(maxHeight: 150),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: tempPayments.length,
                          itemBuilder: (context, index) {
                            final p = tempPayments[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(p['paymentMethod'] as String,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500)),
                                  ),
                                  Text(
                                      '₹${_formatAmount((p['amount'] as num).toDouble())}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setDialogState(
                                        () => tempPayments.removeAt(index)),
                                    child: Icon(Icons.close,
                                        size: 16, color: Colors.red.shade400),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Done button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _splitPayments = tempPayments;
                          });
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Done',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExcessAmountSection(RentalReturnDetail detail) {
    final balanceOrExcess = _calculateBalanceDue(detail);

    // Only show when there's an excess amount (advance > rental total)
    if (balanceOrExcess >= 0) return const SizedBox.shrink();

    final excessAmount = balanceOrExcess.abs();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.receipt_long_rounded,
                    size: 22, color: Colors.orange.shade600),
              ),
              const SizedBox(width: 12),
              AppText(
                text: 'Excess Amount Voucher',
                style: appTextStyle(
                    16, FontWeight.w700, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Excess amount display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Excess Amount',
                  style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                ),
                AppText(
                  text: '₹${_formatAmount(excessAmount)}',
                  style: appTextStyle(14, FontWeight.w700, Colors.green.shade700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Voucher input
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: TextField(
              controller: _voucherController,
              style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
              decoration: InputDecoration(
                hintText: 'Payment Voucher Reference',
                hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                prefixIcon: Icon(Icons.confirmation_number_outlined,
                    size: 18, color: Colors.orange.shade600),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(RentalReturnDetail detail) {
    return Column(
      children: [
        // ── Status Dropdown ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 18, color: _getStatusColor(_selectedStatus)),
              const SizedBox(width: 10),
              AppText(
                text: 'Status:',
                style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedStatus,
                    isDense: true,
                    isExpanded: true,
                    icon: Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.mediumGrey),
                    style: appTextStyle(
                        13, FontWeight.w700, _getStatusColor(_selectedStatus)),
                    items: ['pending', 'completed'].map((status) {
                      final color = _getStatusColor(status);
                      return DropdownMenuItem<String>(
                        value: status,
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedStatus = value;
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Save Button ──
        Consumer<RentalReturnController>(
          builder: (context, controller, child) {
            return GestureDetector(
              onTap: controller.isLoading ? null : () => _onSave(detail),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: controller.isLoading
                      ? AppColors.primaryBlueColor.withOpacity(0.5)
                      : AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: controller.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : AppText(
                          text: 'Save',
                          style: appTextStyle(
                              15, FontWeight.w700, AppColors.whiteColor),
                        ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _onSave(RentalReturnDetail detail) async {
    if (_selectedReturnDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a return date'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    if (_selectedReturnTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a return time'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final returnDateTime = DateTime(
      _selectedReturnDate!.year,
      _selectedReturnDate!.month,
      _selectedReturnDate!.day,
      _selectedReturnTime!.hour,
      _selectedReturnTime!.minute,
    );

    final discountAmount = double.tryParse(_discountController.text) ?? 0;

    // Calculate balance/excess
    double totalRentalAmount = detail.total ?? 0;
    if (detail.billDate != null) {
      final billDate = DateTime.parse(detail.billDate!);
      final difference = returnDateTime.difference(billDate);
      final totalHours = difference.inHours;
      final days = totalHours ~/ 24;
      final hours = totalHours % 24;
      // Rental calculation: rate per hour * total hours
      final ratePerHour = (detail.total ?? 0) / 24;
      totalRentalAmount = ratePerHour * (totalHours > 0 ? totalHours : 1);
    }
    final afterDiscount = totalRentalAmount - discountAmount;
    final advanceAmount = detail.advancePaymentAmount ?? 0;
    final diff = afterDiscount - advanceAmount;
    final balanceDue = diff > 0 ? diff : 0.0;
    final excessAmount = diff < 0 ? diff.abs() : 0.0;

    // Validate payment method when balance due
    String? paymentMethod;
    List<Map<String, dynamic>> paymentDetails = [];

    if (balanceDue > 0) {
      if (_selectedPaymentMethod == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please select a payment method'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }
      paymentMethod = _selectedPaymentMethod;
      if (_selectedPaymentMethod == 'Split Payment') {
        if (_splitPayments.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Please add split payment details'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          return;
        }
        paymentDetails = _splitPayments;
      } else {
        paymentDetails = [
          {'paymentMethod': _selectedPaymentMethod, 'amount': balanceDue}
        ];
      }
    }

    final returnTimeStr = '${_selectedReturnTime!.hour.toString().padLeft(2, '0')}:${_selectedReturnTime!.minute.toString().padLeft(2, '0')}';

    final controller = context.read<RentalReturnController>();
    final success = await controller.submitReturn(
      context: context,
      returnDate: returnDateTime,
      returnTime: returnTimeStr,
      discountAmount: discountAmount,
      balanceDue: balanceDue,
      excessAmount: excessAmount,
      status: _selectedStatus,
      paymentMethod: paymentMethod,
      paymentDetails: paymentDetails,
      excessAmountVoucher: excessAmount > 0 ? _voucherController.text.trim() : null,
      voucherAmount: excessAmount > 0 ? excessAmount : 0,
    );

    if (success && mounted) {
      // Reset to fresh entry state
      setState(() {
        _referenceController.clear();
        _discountController.clear();
        _voucherController.clear();
        _selectedReturnDate = null;
        _selectedReturnTime = null;
        _showAdvanceDetails = false;
        _selectedStatus = 'pending';
        _selectedPaymentMethod = null;
        _splitPayments = [];
      });
      controller.resetData();
    }
  }

  Widget _buildItemCard(RentalReturnItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item name + amount
          Row(
            children: [
              Expanded(
                child: AppText(
                  text: item.itemName ?? '-',
                  style: appTextStyle(
                      13, FontWeight.w600, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppText(
                text: '₹${_formatAmount(item.amount)}',
                style: appTextStyle(
                    13, FontWeight.w700, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Qty x Rate + Discount + Tax
          Row(
            children: [
              AppText(
                text:
                    'Qty: ${item.quantity ?? 0}  ×  ₹${_formatAmount(item.rate)}',
                style:
                    appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
              ),
              if (item.discountPercent != null && item.discountPercent! > 0) ...[
                const SizedBox(width: 10),
                AppText(
                  text: 'Disc: ${item.discountPercent}%',
                  style: appTextStyle(11, FontWeight.w500, Colors.orange),
                ),
              ],
              if (item.tax != null && item.tax! > 0) ...[
                const SizedBox(width: 10),
                AppText(
                  text: 'Tax: ${item.tax}%',
                  style:
                      appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                ),
              ],
            ],
          ),
          // Unit | SAC Code
          if ((item.unit != null && item.unit!.isNotEmpty) ||
              (item.sacCode != null && item.sacCode!.isNotEmpty)) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                if (item.unit != null && item.unit!.isNotEmpty)
                  AppText(
                    text: 'Unit: ${item.unit}',
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                if (item.unit != null && item.unit!.isNotEmpty &&
                    item.sacCode != null && item.sacCode!.isNotEmpty)
                  AppText(
                    text: '  |  ',
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                if (item.sacCode != null && item.sacCode!.isNotEmpty)
                  AppText(
                    text: 'SAC: ${item.sacCode}',
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
              ],
            ),
          ],
          // Serial numbers
          if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.qr_code_2_rounded,
                    size: 14, color: AppColors.primaryBlueColor),
                const SizedBox(width: 4),
                Expanded(
                  child: AppText(
                    text: item.serialNumbers!.join(', '),
                    style: appTextStyle(
                        11, FontWeight.w500, AppColors.primaryBlueColor),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: AppText(
            text: label,
            style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
          ),
        ),
        Expanded(
          child: AppText(
            text: value,
            style: appTextStyle(
                12, FontWeight.w600, valueColor ?? AppColors.primaryTextColor),
          ),
        ),
      ],
    );
  }

  Widget _buildAmountColumn(String label, double? amount,
      {Color? color, bool bold = false}) {
    return Column(
      children: [
        AppText(
          text: label,
          style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
        ),
        const SizedBox(height: 3),
        AppText(
          text: '₹${_formatAmount(amount)}',
          style: appTextStyle(
              13, bold ? FontWeight.w700 : FontWeight.w600,
              color ?? AppColors.primaryTextColor),
        ),
      ],
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'returned':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.mediumGrey;
    }
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  String _formatAmount(double? value) {
    if (value == null) return '0';
    if (value == value.toInt()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }
}
