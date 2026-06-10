import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class EditPurchaseOrderScreen extends StatefulWidget {
  final int purchaseOrderId;

  const EditPurchaseOrderScreen({
    super.key,
    required this.purchaseOrderId,
  });

  @override
  State<EditPurchaseOrderScreen> createState() =>
      _EditPurchaseOrderScreenState();
}

class _EditPurchaseOrderScreenState extends State<EditPurchaseOrderScreen> {
  Map<String, dynamic>? _orderData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchOrderData());
  }

  Future<void> _fetchOrderData() async {
    final controller = Provider.of<PurchaseOrderController>(
      context,
      listen: false,
    );
    final data = await controller.getPurchaseOrderById(
      context: context,
      orderId: widget.purchaseOrderId,
    );
    if (mounted) {
      setState(() {
        _orderData = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    var height = mediaQuery.size.height;
    var width = mediaQuery.size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Edit Purchase Order',
        showBackButton: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orderData == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: AppColors.mediumGrey.withOpacity(0.5),
                      ),
                      SizedBox(height: height * 0.02),
                      AppText(
                        text: "Failed to load order details",
                        style: appTextStyle(
                          16,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isTablet ? (isLandscape ? 32 : 24) : width * 0.05,
                          vertical: isTablet ? 20 : height * 0.02,
                        ),
                        child: Column(
                          spacing: height * 0.02,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Order Info Card
                            _buildOrderDetailsCard(height, width),

                            // Items List
                            _buildItemsSection(height, width),

                            // Total Summary
                            _buildTotalSummary(height, width),

                            SizedBox(height: height * 0.01),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Cancel & Update Buttons
                    _buildBottomButtons(width, height),
                  ],
                ),
    );
  }

  // ==================== Order Details Card ====================

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
  }

  String _buildImageUrl(String imageUrl) {
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) return imageUrl;
    if (_isLocalFile(imageUrl)) return imageUrl;
    if (imageUrl.startsWith('/')) return '${ApiEndpoint.baseUrl}$imageUrl';
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  Widget _buildOrderDetailsCard(double height, double width) {
    final orderNumber = _orderData!['orderNumber'] ?? 'N/A';
    final orderDate = _orderData!['orderDate'];
    final vendorName = _orderData!['vendorName'];
    final branchName = _orderData!['branchName'];
    final remarks = _orderData!['remarks'];

    String formattedDate = 'N/A';
    if (orderDate != null) {
      try {
        final dt = DateTime.parse(orderDate.toString());
        formattedDate = DateFormat('dd MMM yyyy').format(dt);
      } catch (_) {
        formattedDate = orderDate.toString();
      }
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Blue Gradient Header with Order Number
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(width * 0.04),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryBlueColor,
                  AppColors.primaryBlueColor.withOpacity(0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: width * 0.02),
                    AppText(
                      text: orderNumber.toString(),
                      style: appTextStyle(15, FontWeight.w700, Colors.white),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.005,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.white,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      AppText(
                        text: formattedDate,
                        style: appTextStyle(11, FontWeight.w600, Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Details Grid
          Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              children: [
                // Row 1: Vendor & Branch
                Row(
                  children: [
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.store,
                        iconColor: Colors.purple,
                        label: 'Vendor',
                        value:
                            (vendorName == null || vendorName.toString().isEmpty)
                                ? 'N/A'
                                : vendorName.toString().capitalizeFirst(),
                      ),
                    ),
                    SizedBox(width: width * 0.03),
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.business,
                        iconColor: Colors.teal,
                        label: 'Branch',
                        value: (branchName != null &&
                                branchName.toString().isNotEmpty)
                            ? branchName.toString()
                            : 'N/A',
                      ),
                    ),
                  ],
                ),

                // Remarks (if available)
                if (remarks != null && remarks.toString().isNotEmpty) ...[
                  SizedBox(height: height * 0.015),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(width * 0.03),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.amber.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.note, color: Colors.amber[700], size: 16),
                        SizedBox(width: width * 0.02),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: 'Remarks',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w600,
                                  Colors.amber[700]!,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AppText(
                                text: remarks.toString(),
                                style: appTextStyle(
                                  12,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Icon Detail Item ====================

  Widget _buildIconDetailItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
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
                AppText(
                  text: value,
                  style: appTextStyle(
                    12,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Items Section ====================

  Widget _buildItemsSection(double height, double width) {
    final items = (_orderData!['purchaseOrderItems'] as List<dynamic>?) ?? [];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Items (${items.length})",
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              AppText(
                text: "Qty: ${items.fold<num>(0, (sum, item) => sum + ((item as Map<String, dynamic>)['quantity'] ?? 0))}",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),
          if (items.isEmpty)
            AppText(
              text: "No items found",
              style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => Divider(color: Colors.grey.shade200),
              itemBuilder: (context, index) {
                return _buildItemCard(
                  height,
                  width,
                  items[index] as Map<String, dynamic>,
                  index,
                );
              },
            ),
        ],
      ),
    );
  }

  // ==================== Item Card ====================

  void _updateItem(int index, String field, double value) {
    final items = _orderData?['purchaseOrderItems'] as List?;
    if (items == null || index >= items.length) return;
    setState(() {
      final item = items[index] as Map<String, dynamic>;
      item[field] = value;
      _recalculateItem(item);
      _recalculateTotals();
    });
  }

  /// Recalculate derived fields for a single item based on editable fields
  void _recalculateItem(Map<String, dynamic> item) {
    final double quantity = _toDouble(item['quantity']);
    final double rate = _toDouble(item['rate']);
    final double taxPercent = _toDouble(item['taxPercent']);
    final double discountPercent = _toDouble(item['discountPercent']);
    final bool purchaseTaxInclusive = item['purchaseTaxInclusive'] == true;

    final double cost = (purchaseTaxInclusive && taxPercent > 0)
        ? rate / (1 + taxPercent / 100)
        : rate;

    final double costInc = cost * (1 + taxPercent / 100);
    final double gross = cost * quantity;
    final double discountAmount = gross * (discountPercent / 100);
    final double taxableAmount = gross - discountAmount;
    final double taxAmount = taxableAmount * (taxPercent / 100);
    final double lineTotal = taxableAmount + taxAmount;

    final String taxType = (item['taxType'] ?? '').toString();
    double sgstAmount = 0;
    double cgstAmount = 0;
    double igstAmount = 0;
    if (taxType.toUpperCase() == 'IGST') {
      igstAmount = taxAmount;
    } else {
      sgstAmount = taxAmount / 2;
      cgstAmount = taxAmount / 2;
    }

    item['cost'] = cost;
    item['costInc'] = costInc;
    item['gross'] = gross;
    item['discountAmount'] = discountAmount;
    item['taxAmount'] = taxAmount;
    item['sgstAmount'] = sgstAmount;
    item['cgstAmount'] = cgstAmount;
    item['igstAmount'] = igstAmount;
    item['lineTotal'] = lineTotal;
  }

  /// Recalculate order-level totals from all items
  void _recalculateTotals() {
    if (_orderData == null) return;
    final items = (_orderData!['purchaseOrderItems'] as List?) ?? [];

    double subTotal = 0;
    double totalTax = 0;
    double totalDiscount = 0;

    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final double quantity = _toDouble(item['quantity']);
      final double cost = _toDouble(item['cost']);
      final double gross = cost * quantity;
      subTotal += gross;
      totalDiscount += _toDouble(item['discountAmount']);
      totalTax += _toDouble(item['taxAmount']);
    }

    _orderData!['subTotal'] = subTotal;
    _orderData!['taxAmount'] = totalTax;
    _orderData!['discountAmount'] = totalDiscount;
    _orderData!['grandTotal'] = subTotal - totalDiscount + totalTax;
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  Widget _buildItemCard(
    double height,
    double width,
    Map<String, dynamic> item,
    int index,
  ) {
    final itemName =
        (item['itemName'] ?? item['productName'] ?? 'N/A').toString();
    final variantName = item['variantName'];
    final itemImageUrl = item['itemImageUrl'];
    final quantity = item['quantity'] ?? 0;
    final rate = item['rate'] ?? 0;
    final saleRate = item['saleRate'] ?? 0;
    final mrp = item['mrp'] ?? 0;
    final cost = item['cost'] ?? 0;
    final costInc = item['costInc'] ?? 0;
    final gross = item['gross'] ?? 0;
    final taxPercent = item['taxPercent'] ?? 0;
    final taxAmount = item['taxAmount'] ?? 0;
    final discountPercent = item['discountPercent'] ?? 0;
    final discountAmount = item['discountAmount'] ?? 0;
    final lineTotal = item['lineTotal'] ?? item['grandTotal'] ?? 0;
    final gstType = item['purchaseGstType'] ?? '';
    final taxInclusive = item['purchaseTaxInclusive'] == true ||
        gstType.toString().toLowerCase() == 'inclusive';

    final displayName =
        (variantName != null && variantName.toString().isNotEmpty)
            ? '${itemName.capitalizeFirst()}-${variantName.toString().capitalizeFirst()}'
            : itemName.capitalizeFirst();

    return Container(
      padding: EdgeInsets.symmetric(vertical: height * 0.012),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Name & Image Row
          Row(
            children: [
              // Item Image
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: (itemImageUrl != null &&
                        itemImageUrl.toString().isNotEmpty)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _isLocalFile(itemImageUrl.toString())
                            ? Image.file(
                                File(itemImageUrl.toString()),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Colors.grey.shade400,
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: _buildImageUrl(itemImageUrl.toString()),
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                      )
                    : Icon(
                        Icons.inventory_2_outlined,
                        size: 18,
                        color: Colors.grey.shade400,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: displayName,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (taxInclusive || !taxInclusive)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: taxInclusive
                              ? Colors.purple.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: AppText(
                          text: taxInclusive ? 'Inclusive' : 'Exclusive',
                          style: appTextStyle(
                            8,
                            FontWeight.w600,
                            taxInclusive
                                ? Colors.purple
                                : Colors.orange[700]!,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Line Total
              AppText(
                text: '₹${_fmtNum(lineTotal)}',
                style: appTextStyle(14, FontWeight.w700, Colors.green[700]!),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Value Boxes Row: Qty, Purchase Rate, Sale Rate, MRP, Disc %
          Row(
            children: [
              _buildEditableField(
                'Qty',
                (quantity is num) ? quantity.toDouble() : double.tryParse(quantity.toString()) ?? 0,
                (v) => _updateItem(index, 'quantity', v),
                isInteger: false,
              ),
              const SizedBox(width: 8),
              _buildEditableField(
                'Purchase Rate',
                (rate is num) ? rate.toDouble() : double.tryParse(rate.toString()) ?? 0,
                (v) => _updateItem(index, 'rate', v),
                flex: 3,
              ),
              const SizedBox(width: 8),
              _buildEditableField(
                'Sale Rate',
                (saleRate is num) ? saleRate.toDouble() : double.tryParse(saleRate.toString()) ?? 0,
                (v) => _updateItem(index, 'saleRate', v),
              ),
              const SizedBox(width: 8),
              _buildEditableField(
                'MRP',
                (mrp is num) ? mrp.toDouble() : double.tryParse(mrp.toString()) ?? 0,
                (v) => _updateItem(index, 'mrp', v),
              ),
              const SizedBox(width: 8),
              _buildEditableField(
                'Disc %',
                (discountPercent is num) ? discountPercent.toDouble() : double.tryParse(discountPercent.toString()) ?? 0,
                (v) => _updateItem(index, 'discountPercent', v),
                isPercent: true,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Cost/Gross Info & Tax/Total Info Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Side - Cost, Cost Inc, Gross
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Cost', '₹${_fmtNum(cost)}', Colors.black),
                    const SizedBox(height: 4),
                    _buildInfoRow('Cost Inc', '₹${_fmtNum(costInc)}', Colors.black),
                    const SizedBox(height: 4),
                    _buildInfoRow('Gross', '₹${_fmtNum(gross)}', Colors.black),
                  ],
                ),
              ),
              // Right Side - GST, Tax Amount, Discount, Total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildInfoRow('GST', '${_fmtPercent(taxPercent)}%', Colors.black, alignEnd: true),
                    const SizedBox(height: 4),
                    _buildInfoRow('Tax Amount', '₹${_fmtNum(taxAmount)}', Colors.black, alignEnd: true),
                    const SizedBox(height: 4),
                    _buildInfoRow('Discount', '₹${_fmtNum(discountAmount)}', Colors.red, alignEnd: true),
                    const SizedBox(height: 4),
                    _buildInfoRow('Total', '₹${_fmtNum(lineTotal)}', Colors.green.shade700, alignEnd: true),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    double value,
    Function(double) onChanged, {
    bool isPercent = false,
    bool isInteger = false,
    int flex = 2,
  }) {
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.hintTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primaryBlueColor.withOpacity(0.5),
              ),
            ),
            child: _SelectAllTextField(
              value: isInteger
                  ? value.toInt().toString()
                  : isPercent
                      ? value.toStringAsFixed(0)
                      : value.toStringAsFixed(1),
              isPercent: isPercent,
              isInteger: isInteger,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    Color valueColor, {
    bool alignEnd = false,
  }) {
    return Row(
      mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Text(
          '$label : ',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryTextColor,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  // ==================== Total Summary ====================

  Widget _buildTotalSummary(double height, double width) {
    final subTotal = _orderData!['subTotal'] ?? 0;
    final taxAmount = _orderData!['taxAmount'] ?? 0;
    final discountAmount = _orderData!['discountAmount'] ?? 0;
    final grandTotal = _orderData!['grandTotal'] ?? 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSummaryRow("Sub Total", "₹${_fmtNum(subTotal)}"),
          SizedBox(height: height * 0.01),
          _buildSummaryRow(
            "Discount",
            "-₹${_fmtNum(discountAmount)}",
            valueColor: Colors.red,
          ),
          SizedBox(height: height * 0.01),
          _buildSummaryRow("Tax Amount", "₹${_fmtNum(taxAmount)}"),
          SizedBox(height: height * 0.015),
          Container(
            padding: EdgeInsets.symmetric(
              vertical: height * 0.015,
              horizontal: width * 0.03,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: "Grand Total",
                  style: appTextStyle(
                    15,
                    FontWeight.w700,
                    AppColors.primaryBlueColor,
                  ),
                ),
                AppText(
                  text: "₹${_fmtNum(grandTotal)}",
                  style: appTextStyle(
                    16,
                    FontWeight.w700,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Bottom Buttons ====================

  Widget _buildBottomButtons(double width, double height) {
    final bool isTablet = width >= 600;
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? (isLandscape ? 32 : 24) : width * 0.05,
        vertical: isTablet ? 12 : height * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Cancel Button
          Expanded(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: height * 0.018),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.mediumGrey,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: AppText(
                    text: "Cancel",
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: width * 0.03),
          // Update Button
          Expanded(
            child: GestureDetector(
              onTap: _updatePurchaseOrder,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: height * 0.018),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: AppText(
                    text: "Update",
                    style: appTextStyle(15, FontWeight.w700, Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Update Purchase Order ====================

  Future<void> _updatePurchaseOrder() async {
    if (_orderData == null) return;

    final controller = Provider.of<PurchaseOrderController>(
      context,
      listen: false,
    );

    // Build purchaseOrderItems from current (edited) items
    final items = _orderData!['purchaseOrderItems'] as List? ?? [];
    final purchaseOrderItems = items.map((item) {
      final map = item as Map<String, dynamic>;
      final Map<String, dynamic> purchaseItem = {
        'itemId': map['itemId'] ?? 0,
        'quantity': map['quantity'] ?? 0,
        'rate': map['rate'] ?? 0,
        'saleRate': map['saleRate'] ?? 0,
        'mrp': map['mrp'] ?? 0,
        'discountPercent': map['discountPercent'] ?? 0,
        'saleTaxInclusive': map['saleTaxInclusive'] ?? true,
        'purchaseTaxInclusive': map['purchaseTaxInclusive'] ?? true,
        'multiplier': map['multiplier'] ?? 0,
        'variantName': map['variantName'] ?? '',
      };
      final variantId = map['variantId'];
      if (variantId != null && variantId != 0) {
        purchaseItem['variantId'] = variantId;
      }
      return purchaseItem;
    }).toList();

    final body = {
      'vendorId': _orderData!['vendorId'] ?? 0,
      'orderDate': _orderData!['orderDate'] ?? DateTime.now().toIso8601String(),
      'subTotal': _orderData!['subTotal'] ?? 0,
      'taxAmount': _orderData!['taxAmount'] ?? 0,
      'discountAmount': _orderData!['discountAmount'] ?? 0,
      'grandTotal': _orderData!['grandTotal'] ?? 0,
      'paymentType': _orderData!['paymentType'] ?? 'Cash',
      'taxType': _orderData!['taxType'] ?? 'GST',
      'remarks': _orderData!['remarks'] ?? '',
      'purchaseOrderItems': purchaseOrderItems,
    };

    final success = await controller.updatePurchaseOrder(
      context: context,
      orderId: widget.purchaseOrderId,
      body: body,
    );

    if (!mounted) return;

    if (success) {
      NotifySnackBar.show(
        'Purchase Order updated successfully!',
        SnackBarType.Success,
      );
      Navigator.pop(context);
    } else {
      NotifySnackBar.show(
        controller.errorMessage ?? 'Failed to update Purchase Order',
      );
    }
  }

  // ==================== Helper Widgets ====================

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            14,
            FontWeight.w600,
            valueColor ?? AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  String _fmtNum(dynamic value) {
    if (value == null) return '0.00';
    if (value is num) return value.toStringAsFixed(2);
    final parsed = num.tryParse(value.toString());
    return parsed?.toStringAsFixed(2) ?? '0.00';
  }

  String _fmtPercent(dynamic value) {
    if (value == null) return '0';
    if (value is num) return value.toStringAsFixed(0);
    return value.toString();
  }
}

/// A TextField that auto-selects all text on tap for quick editing
class _SelectAllTextField extends StatefulWidget {
  final String value;
  final bool isPercent;
  final bool isInteger;
  final Function(double) onChanged;

  const _SelectAllTextField({
    required this.value,
    required this.isPercent,
    required this.isInteger,
    required this.onChanged,
  });

  @override
  State<_SelectAllTextField> createState() => _SelectAllTextFieldState();
}

class _SelectAllTextFieldState extends State<_SelectAllTextField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      _isFocused = _focusNode.hasFocus;
      if (!_isFocused) {
        if (_controller.text != widget.value) {
          _controller.text = widget.value;
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SelectAllTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isFocused &&
        oldWidget.value != widget.value &&
        _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: TextInputType.numberWithOptions(
        decimal: !widget.isPercent && !widget.isInteger,
      ),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryTextColor,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 10,
        ),
        border: InputBorder.none,
      ),
      onTap: () {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      },
      inputFormatters: widget.isPercent || widget.isInteger
          ? [FilteringTextInputFormatter.digitsOnly]
          : [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
      onChanged: (text) {
        final parsed = double.tryParse(text);
        if (parsed != null) {
          if (widget.isPercent && parsed > 100) return;
          if (widget.isInteger && parsed < 1) return;
          widget.onChanged(parsed);
        }
      },
    );
  }
}
