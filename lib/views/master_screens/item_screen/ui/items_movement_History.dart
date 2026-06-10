import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/model/GetStockmovementHistory_model.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/widgets/movement_date_filter_sheet.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ItemsMovementHistory extends StatefulWidget {
  final int id;
  final DateTime? fromDate;
  final DateTime? toDate;
  const ItemsMovementHistory({
    super.key,
    required this.id,
    this.fromDate,
    this.toDate,
  });

  @override
  State<ItemsMovementHistory> createState() => _ItemsMovementHistoryState();
}

class _ItemsMovementHistoryState extends State<ItemsMovementHistory> {
  int? _expandedIndex;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.fromDate;
    _toDate = widget.toDate;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchHistory();
    });
  }

  void _fetchHistory() {
    final fromDateStr = _fromDate != null
        ? DateFormat('yyyy-MM-dd').format(_fromDate!)
        : null;
    final toDateStr = _toDate != null
        ? DateFormat('yyyy-MM-dd').format(_toDate!)
        : null;
    context.read<ItemsController>().fetchItemMovementHistory(
          context: context,
          id: widget.id,
          fromDate: fromDateStr,
          toDate: toDateStr,
        );
  }

  Future<void> _showDateFilterSheet() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MovementDateFilterSheet(
        initialFromDate: _fromDate,
        initialToDate: _toDate,
      ),
    );

    if (result != null) {
      setState(() {
        _fromDate = result['fromDate'];
        _toDate = result['toDate'];
      });
      _fetchHistory();
    }
  }

  String _getDateRangeLabel() {
    if (_fromDate == null && _toDate == null) return 'All Time';
    final from = _fromDate != null
        ? DateFormat('dd MMM').format(_fromDate!)
        : '';
    final to = _toDate != null
        ? DateFormat('dd MMM').format(_toDate!)
        : '';
    if (from == to) return from;
    return '$from - $to';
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
        title: "Movement History",
        showBackButton: true,
        actions: [
          GestureDetector(
            onTap: _showDateFilterSheet,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 4),
                  AppText(
                    text: _getDateRangeLabel(),
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Consumer<ItemsController>(
        builder: (context, controller, child) {
          final historyList = controller.getItemMovementHistory;

          if (controller.isLoading) {
            return SizedBox.shrink();
          }

          if (historyList.isEmpty) {
            return _buildEmptyState(height, width);
          }

          final history = historyList.first;
          final movements = history.movements ?? [];

          return Column(
            children: [
              // Item Info Header
              _buildItemHeader(history, height, width),

              // Table Header
              _buildTableHeader(width),

              // Movement List
              Expanded(
                child: movements.isEmpty
                    ? _buildEmptyState(height, width)
                    : RefreshIndicator(
                        color: AppColors.primaryBlueColor,
                        onRefresh: () async {
                          _fetchHistory();
                        },
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: movements.length,
                          itemBuilder: (context, index) {
                            return _buildTableRow(
                              movements[index],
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

  Widget _buildItemHeader(
    GetStockmovementHistory history,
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
      child: Row(
        children: [
          // Item Info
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
                    Icons.inventory_2_outlined,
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
                        text: history.itemName ?? 'N/A',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                      ),
                      AppText(
                        text: history.itemCode ?? 'N/A',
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
          // Current Stock
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                AppText(
                  text: 'Stock',
                  style: appTextStyle(
                    10,
                    FontWeight.w500,
                    AppColors.whiteColor.withOpacity(0.8),
                  ),
                ),
                AppText(
                  text: '${history.currentStock ?? 0}',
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
          _headerCell('Date', flex: 2, width: width),
          _headerCell('Type', flex: 2, width: width),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Stock', flex: 1, width: width, align: TextAlign.center),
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
        style: appTextStyle(
          11,
          FontWeight.w600,
          AppColors.mediumGrey,
        ),
        textAlign: align,
      ),
    );
  }

  Widget _buildTableRow(
    Movement movement,
    int index,
    double height,
    double width,
  ) {
    final isPositive = (movement.quantityMoved ?? 0) > 0;
    final qtyColor = isPositive ? AppColors.green : AppColors.lightRed;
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
                // Date
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: _formatDateShort(movement.movementDate),
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: _formatTime(movement.movementDate),
                        style: appTextStyle(
                          10,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Type
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: _getShortType(movement.movementType),
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: movement.referenceNumber ?? '-',
                        style: appTextStyle(
                          10,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Qty
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.015,
                      vertical: height * 0.004,
                    ),
                    decoration: BoxDecoration(
                      color: qtyColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: AppText(
                      text: '${isPositive ? '+' : ''}${movement.quantityMoved ?? 0}',
                      style: appTextStyle(
                        12,
                        FontWeight.w700,
                        qtyColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                // Stock After
                Expanded(
                  flex: 1,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppText(
                        text: '${movement.stockAfterMovement ?? 0}',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        textAlign: TextAlign.center,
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
              children: [
                // Details Grid
                Row(
                  children: [
                    _detailItem('Rate', '₹${movement.rate ?? 0}', width),
                    _detailItem(
                      'Tax (${movement.taxPercent ?? 0}%)',
                      '₹${_formatAmount(movement.taxAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Total',
                      '₹${_formatAmount(movement.totalAmount?.abs())}',
                      width,
                      isHighlighted: true,
                    ),
                  ],
                ),
                if ((movement.partyName != null && movement.partyName!.isNotEmpty) ||
                    (movement.remarks != null && movement.remarks!.isNotEmpty))
                  Padding(
                    padding: EdgeInsets.only(top: height * 0.01),
                    child: Row(
                      children: [
                        if (movement.partyName != null && movement.partyName!.isNotEmpty)
                          Expanded(
                            child: _detailItem(
                              'Party',
                              movement.partyName!,
                              width,
                            ),
                          ),
                        if (movement.remarks != null && movement.remarks!.isNotEmpty)
                          Expanded(
                            flex: 2,
                            child: _detailItem(
                              'Remarks',
                              movement.remarks!,
                              width,
                            ),
                          ),
                      ],
                    ),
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
    bool isHighlighted = false,
  }) {
    return Expanded(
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
          SizedBox(height: 2),
          AppText(
            text: value,
            style: appTextStyle(
              12,
              isHighlighted ? FontWeight.w700 : FontWeight.w600,
              isHighlighted ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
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
            Icons.history_toggle_off_rounded,
            size: width * 0.15,
            color: AppColors.mediumGrey.withOpacity(0.4),
          ),
          SizedBox(height: height * 0.015),
          AppText(
            text: 'No movement history',
            style: appTextStyle(
              14,
              FontWeight.w600,
              AppColors.mediumGrey,
            ),
          ),
          SizedBox(height: height * 0.005),
          AppText(
            text: 'No stock movements recorded yet',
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

  String _formatTime(DateTime? date) {
    if (date == null) return '';
    return DateFormat('hh:mm a').format(date);
  }

  String _getShortType(String? type) {
    if (type == null) return '-';
    if (type.contains('Return')) return 'Return';
    if (type.contains('Purchase')) return 'Purchase';
    if (type.contains('Sale')) return 'Sale';
    return type;
  }

  String _formatAmount(num? amount) {
    if (amount == null) return '0';
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }
}