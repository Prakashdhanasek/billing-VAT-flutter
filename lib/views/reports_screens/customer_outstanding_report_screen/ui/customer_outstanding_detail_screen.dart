import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/controller/customer_outstanding_controller.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/widgets/outstanding_detail_filter_dialog.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_by_id_outstatnding_response_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CustomerOutstandingDetailScreen extends StatefulWidget {
  final int customerId;
  final String customerName;

  const CustomerOutstandingDetailScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerOutstandingDetailScreen> createState() =>
      _CustomerOutstandingDetailScreenState();
}

class _CustomerOutstandingDetailScreenState
    extends State<CustomerOutstandingDetailScreen> {
  int? _expandedIndex;

  // Filter state
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerOutstandingController>().clearOutstandingDetail();
      _fetchData();
    });
  }

  void _fetchData() {
    context.read<CustomerOutstandingController>().getOutstandingByCustomerId(
          context: context,
          customerId: widget.customerId,
          fromDate: _fromDate,
          toDate: _toDate,
        );
  }

  bool get _hasActiveFilters => _fromDate != null || _toDate != null;

  void _clearFilters() {
    setState(() {
      _fromDate = null;
      _toDate = null;
    });
    _fetchData();
  }

  Future<void> _showFilterDialog() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: OutstandingDetailFilterDialog(
          initialFromDate: _fromDate,
          initialToDate: _toDate,
          isInitial: false,
        ),
      ),
    );

    if (result != null) {
      if (result['reset'] == true) {
        _clearFilters();
        return;
      }
      setState(() {
        _fromDate = result['fromDate'];
        _toDate = result['toDate'];
      });
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        backgroundColor: AppColors.whiteColor,
        centerTitle: true,
        title: "Outstanding Details",
        showBackButton: true,
        actions: [
          GestureDetector(
            onTap: _showFilterDialog,
            child: Container(
              padding: EdgeInsets.all(width * 0.02),
              decoration: BoxDecoration(
                color: _hasActiveFilters
                    ? AppColors.primaryBlueColor.withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: _hasActiveFilters
                    ? Border.all(color: AppColors.primaryBlueColor, width: 1)
                    : null,
              ),
              child: Image.asset(
                AppAssets.filter,
                height: height * 0.023,
                color: _hasActiveFilters ? AppColors.primaryBlueColor : null,
              ),
            ),
          ),
        ],
      ),
      body: Consumer<CustomerOutstandingController>(
        builder: (context, controller, child) {
          final outstandingDetail = controller.outstandingDetail;

          if (controller.isLoading) {
            return const SizedBox.shrink();
          }

          if (outstandingDetail == null) {
            return _buildEmptyState(height, width);
          }

          final transactions = controller.filteredTransactions;

          return Column(
            children: [
              // Customer Info Header
              _buildCustomerHeader(outstandingDetail, height, width, transactions.length),

              // Filter indicator
              if (_hasActiveFilters)
                _buildFilterIndicator(height, width, transactions.length),

              // Table Header
              _buildTableHeader(width),

              // Transactions List
              Expanded(
                child: transactions.isEmpty
                    ? _buildEmptyTransactions(height, width)
                    : ListView.builder(
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          return _buildTableRow(
                            transactions[index],
                            index,
                            height,
                            width,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterIndicator(double height, double width, int resultCount) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.01,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.006,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primaryBlueColor, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.date_range,
                  color: AppColors.primaryBlueColor,
                  size: 14,
                ),
                SizedBox(width: width * 0.01),
                AppText(
                  text:
                      '${_formatDateShort(_fromDate)} - ${_formatDateShort(_toDate)}',
                  style: appTextStyle(
                    11,
                    FontWeight.w600,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: width * 0.02),
          GestureDetector(
            onTap: _clearFilters,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.03,
                vertical: height * 0.006,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.close, color: Colors.grey, size: 12),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: 'Clear',
                    style: appTextStyle(11, FontWeight.w500, Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          AppText(
            text: '$resultCount results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerHeader(
    CustomerByIdOutstandingResponseModel detail,
    double height,
    double width,
    int transactionCount,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.015,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Customer Info
              Expanded(
                child: Row(
                  children: [
                    Container(
                      height: height * 0.05,
                      width: width * 0.11,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.person_outline,
                          color: AppColors.primaryBlueColor,
                          size: width * 0.06,
                        ),
                      ),
                    ),
                    SizedBox(width: width * 0.03),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: widget.customerName,
                            style: appTextStyle(
                              16,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: height * 0.003),
                          AppText(
                            text:
                                '$transactionCount Transaction(s)',
                            style: appTextStyle(
                              12,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Total Credit + Total Outstanding
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.006,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.08),
                      border: Border.all(color: Colors.green, width: 1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText(
                          text: 'Total Credit',
                          style: appTextStyle(
                            10,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                        SizedBox(height: height * 0.002),
                        AppText(
                          text: '₹${_formatAmount(detail.totalCreditAmount)}',
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.006),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.006,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withOpacity(0.1),
                      border: Border.all(color: AppColors.yellow, width: 1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText(
                          text: 'Total Outstanding',
                          style: appTextStyle(
                            10,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                        SizedBox(height: height * 0.002),
                        AppText(
                          text: '₹${_formatAmount(detail.totalOutstandingAmount)}',
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            AppColors.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('No', flex: 1, width: width),
          _headerCell('Date', flex: 2, width: width),
          _headerCell('Invoice', flex: 2, width: width),
          _headerCell('Debit', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Credit', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Balance', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _headerCell(
    String text, {
    required int flex,
    required double width,
    TextAlign align = TextAlign.left,
  }) {
    return Expanded(
      flex: flex,
      child: AppText(
        text: text,
        style: appTextStyle(11, FontWeight.w600, AppColors.mediumGrey),
        textAlign: align,
      ),
    );
  }

  Widget _buildTableRow(
    OutstandingTransaction transaction,
    int index,
    double height,
    double width,
  ) {
    final isDebit = (transaction.debitAmount ?? 0) > 0;
    final isExpanded = _expandedIndex == index;

    return Column(
      children: [
        // Main Row
        InkWell(
          onTap: () {
            setState(() {
              _expandedIndex = isExpanded ? null : index;
            });
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.012,
            ),
            decoration: BoxDecoration(
              color: isExpanded
                  ? AppColors.primaryBlueColor.withOpacity(0.03)
                  : AppColors.whiteColor,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.borderColor.withOpacity(0.5),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                // No
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${transaction.no ?? (index + 1)}',
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: _formatDateShort(
                      transaction.invoiceDate != null
                          ? DateTime.tryParse(transaction.invoiceDate!)
                          : null,
                    ),
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Invoice
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: transaction.invoiceNo ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: transaction.invoiceType ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Debit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (transaction.debitAmount ?? 0) > 0
                        ? _formatAmount(transaction.debitAmount)
                        : '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      (transaction.debitAmount ?? 0) > 0
                          ? Colors.red
                          : AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Credit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (transaction.creditAmount ?? 0) > 0
                        ? _formatAmount(transaction.creditAmount)
                        : '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      (transaction.creditAmount ?? 0) > 0
                          ? AppColors.green
                          : AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Balance
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: _formatAmount(transaction.balanceAmount),
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Expanded Details
        if (isExpanded)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(width * 0.03),
            decoration: BoxDecoration(
              color: AppColors.lightGrey.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.borderColor,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _detailItem(
                      'Invoice No',
                      transaction.invoiceNo ?? '-',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                    _detailItem(
                      'Type',
                      transaction.invoiceType ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Customer',
                      transaction.customerName ?? '-',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),
                Row(
                  children: [
                    _detailItem(
                      'Date',
                      _formatDateTime(
                        transaction.invoiceDate != null
                            ? DateTime.tryParse(transaction.invoiceDate!)
                            : null,
                      ),
                      width,
                    ),
                    _detailItem(
                      'Debit',
                      '₹${_formatAmount(transaction.debitAmount)}',
                      width,
                      valueColor: (transaction.debitAmount ?? 0) > 0
                          ? Colors.red
                          : null,
                    ),
                    _detailItem(
                      'Credit',
                      '₹${_formatAmount(transaction.creditAmount)}',
                      width,
                      valueColor: (transaction.creditAmount ?? 0) > 0
                          ? AppColors.green
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _detailItem(
    String label,
    String value,
    double width, {
    Color? valueColor,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: label,
            style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
          ),
          const SizedBox(height: 2),
          AppText(
            text: value,
            style: appTextStyle(
              12,
              valueColor != null ? FontWeight.w700 : FontWeight.w600,
              valueColor ?? AppColors.primaryTextColor,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(double height, double width) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: width * 0.15,
            color: AppColors.mediumGrey.withOpacity(0.4),
          ),
          SizedBox(height: height * 0.015),
          AppText(
            text: 'No transactions',
            style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
          ),
          SizedBox(height: height * 0.005),
          AppText(
            text: 'Select a date range to view transactions',
            style: appTextStyle(
              12,
              FontWeight.w400,
              AppColors.mediumGrey.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions(double height, double width) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: width * 0.12,
            color: AppColors.mediumGrey.withOpacity(0.4),
          ),
          SizedBox(height: height * 0.015),
          AppText(
            text: 'No transactions found',
            style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
          ),
          SizedBox(height: height * 0.005),
          AppText(
            text: 'No outstanding transactions for this period',
            style: appTextStyle(
              12,
              FontWeight.w400,
              AppColors.mediumGrey.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateShort(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MMM yy').format(date);
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  String _formatAmount(num? amount) {
    if (amount == null) return '0';
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }
}
