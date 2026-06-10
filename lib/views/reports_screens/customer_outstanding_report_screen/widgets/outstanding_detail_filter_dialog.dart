import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class OutstandingDetailFilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;
  final bool isInitial;

  const OutstandingDetailFilterDialog({
    super.key,
    this.initialFromDate,
    this.initialToDate,
    this.isInitial = false,
  });

  @override
  State<OutstandingDetailFilterDialog> createState() =>
      _OutstandingDetailFilterDialogState();
}

class _OutstandingDetailFilterDialogState
    extends State<OutstandingDetailFilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;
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
        if (isFromDate) {
          _fromDate = picked;
          // If toDate is before fromDate, clear toDate
          if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
            _toDate = null;
          }
        } else {
          _toDate = picked;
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

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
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
          child: Padding(
            padding: EdgeInsets.only(
              left: width * 0.05,
              right: width * 0.05,
              top: height * 0.02,
              bottom: mediaQuery.viewInsets.bottom + height * 0.02,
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
                        : 'Filter Outstanding',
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
