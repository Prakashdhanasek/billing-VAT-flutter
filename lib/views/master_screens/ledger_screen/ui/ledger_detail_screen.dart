import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/model/get_ledger_detail_model.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/widgets/ledger_detail_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class LedgerDetailScreen extends StatefulWidget {
  final int ledgerId;
  final bool isSalesLedger;
  const LedgerDetailScreen({
    super.key,
    required this.ledgerId,
    this.isSalesLedger = false,
  });

  @override
  State<LedgerDetailScreen> createState() => _LedgerDetailScreenState();
}

class _LedgerDetailScreenState extends State<LedgerDetailScreen> {
  int? _expandedIndex;

  // Filter state
  DateTime? _fromDate;
  DateTime? _toDate;
  String _saleType = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Clear previous ledger data before showing filter dialog
      context.read<LedgerController>().clearLedgerDetail();
      _showFilterDialog(isInitial: true);
    });
  }

  void _fetchData() {
    context.read<LedgerController>().fetchLedgerDetail(
      context: context,
      ledgerId: widget.ledgerId,
      fromDate: _fromDate,
      toDate: _toDate,
      saleType: _saleType,
    );
  }

  bool get _hasActiveFilters => _fromDate != null || _toDate != null || _saleType != 'all';

  void _clearFilters() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _saleType = 'all';
    });
    // Clear data and show filter dialog again instead of calling API without filters
    context.read<LedgerController>().clearLedgerDetail();
    _showFilterDialog(isInitial: true);
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => PopScope(
        canPop: !isInitial,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: LedgerDetailFilterDialog(
            initialFromDate: _fromDate,
            initialToDate: _toDate,
            initialSaleType: _saleType,
            isInitial: isInitial,
            showInvoiceTypeFilter: widget.isSalesLedger,
          ),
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
        _saleType = (result['saleType'] as String?) ?? 'all';
      });
      _fetchData();
    } else if (isInitial) {
      // If initial dialog is dismissed without selecting dates, go back
      if (mounted) {
        Navigator.pop(context);
      }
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
        title: "Ledger Details",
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
      body: Consumer<LedgerController>(
        builder: (context, controller, child) {
          final ledgerDetail = controller.ledgerDetail;

          if (controller.isLoading) {
            return SizedBox.shrink();
          }

          if (ledgerDetail == null) {
            return _buildEmptyState(height, width);
          }

          final transactions = ledgerDetail.transactions ?? [];

          return Column(
            children: [
              // Ledger Info Header
              _buildLedgerHeader(ledgerDetail, height, width),

              // Filter indicator
              if (_hasActiveFilters)
                _buildFilterIndicator(height, width, transactions.length),

              // Table Header
              _buildTableHeader(width),

              // Transactions List
              Expanded(
                child: transactions.isEmpty
                    ? _buildEmptyState(height, width)
                    : RefreshIndicator(
                        color: AppColors.primaryBlueColor,
                        onRefresh: () async {
                          _fetchData();
                        },
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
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
                  Icons.filter_list,
                  color: AppColors.primaryBlueColor,
                  size: 14,
                ),
                SizedBox(width: width * 0.01),
                AppText(
                  text: "Filters Applied",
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
                  Icon(Icons.clear, color: Colors.grey[600], size: 14),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: "Clear",
                    style: appTextStyle(11, FontWeight.w600, Colors.grey[600]!),
                  ),
                ],
              ),
            ),
          ),
          Spacer(),
          AppText(
            text: '$resultCount results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerHeader(
    GetLedgerDetailModel ledger,
    double height,
    double width,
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
              // Ledger Info
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(width * 0.02),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.book_outlined,
                        color: AppColors.primaryBlueColor,
                        size: width * 0.05,
                      ),
                    ),
                    SizedBox(width: width * 0.025),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: ledger.ledgerTitle ?? 'N/A',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 1,
                          ),
                          AppText(
                            text: ledger.accountGroupName ?? 'N/A',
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
              // Closing Balance
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.03,
                  vertical: height * 0.008,
                ),
                decoration: BoxDecoration(
                  color: (ledger.closingBalance ?? 0) >= 0
                      ? AppColors.green
                      : AppColors.lightRed,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  children: [
                    AppText(
                      text: 'Balance',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.whiteColor.withOpacity(0.8),
                      ),
                    ),
                    AppText(
                      text: '₹${_formatAmount(ledger.closingBalance)}',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.whiteColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.01),
          // Opening Balance Row
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.borderColor, width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  text: 'Opening Balance: ',
                  style: appTextStyle(
                    12,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                AppText(
                  text: '₹${_formatAmount(ledger.openingBalance)}',
                  style: appTextStyle(
                    12,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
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
          _headerCell('Particular', flex: 3, width: width),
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
    LedgerTransaction transaction,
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
                    text: '${transaction.no ?? index + 1}',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: _formatDateShort(transaction.invoiceDate),
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Particular
                Expanded(
                  flex: 3,
                  child: Tooltip(
                    message: '${transaction.particular ?? '-'}\n${transaction.invoiceNumber ?? '-'}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: transaction.particular ?? '-',
                          style: appTextStyle(
                            12,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        AppText(
                          text: transaction.invoiceNumber ?? '-',
                          style: appTextStyle(
                            10,
                            FontWeight.w400,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Debit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (transaction.debitAmount ?? 0) > 0
                        ? '₹${_formatAmount(transaction.debitAmount)}'
                        : '-',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      (transaction.debitAmount ?? 0) > 0
                          ? AppColors.lightRed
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
                        ? '₹${_formatAmount(transaction.creditAmount)}'
                        : '-',
                    style: appTextStyle(
                      12,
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: AppText(
                          text: '₹${_formatAmount(transaction.balanceAmount)}',
                          style: appTextStyle(
                            12,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      SizedBox(width: width * 0.01),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: width * 0.04,
                        color: AppColors.mediumGrey,
                      ),
                    ],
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
                  color: AppColors.primaryBlueColor.withOpacity(0.2),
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
                      'Invoice Type',
                      transaction.invoiceType ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Invoice No',
                      transaction.invoiceNumber ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Date & Time',
                      _formatDateTime(transaction.invoiceDate),
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'Debit Amount',
                      '₹${_formatAmount(transaction.debitAmount)}',
                      width,
                      valueColor: (transaction.debitAmount ?? 0) > 0
                          ? AppColors.lightRed
                          : null,
                    ),
                    _detailItem(
                      'Credit Amount',
                      '₹${_formatAmount(transaction.creditAmount)}',
                      width,
                      valueColor: (transaction.creditAmount ?? 0) > 0
                          ? AppColors.green
                          : null,
                    ),
                    _detailItem(
                      'Running Balance',
                      '₹${_formatAmount(transaction.balanceAmount)}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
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
          SizedBox(height: 2),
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
            text: 'No transactions recorded for this ledger',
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
