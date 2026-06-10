import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';

import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class PurchaseOrderItemsScreen extends StatefulWidget {
  final int purchaseOrderId;

  const PurchaseOrderItemsScreen({
    super.key,
    required this.purchaseOrderId,
  });

  @override
  State<PurchaseOrderItemsScreen> createState() =>
      _PurchaseOrderItemsScreenState();
}

class _PurchaseOrderItemsScreenState extends State<PurchaseOrderItemsScreen> {
  Map<String, dynamic>? _orderData;
  bool _isLoading = true;
  String _paymentType = 'Cash';
  String _taxType = 'GST';
  final TextEditingController _sharePhoneController = TextEditingController();

  // Serial number tracking for items with serialNumberAvailable == true
  final Map<int, List<TextEditingController>> _serialControllers = {};
  final Map<int, bool> _serialExpanded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchOrderData());
  }

  @override
  void dispose() {
    _sharePhoneController.dispose();
    // Dispose serial number controllers
    for (final list in _serialControllers.values) {
      for (final c in list) {
        c.dispose();
      }
    }
    super.dispose();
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
        // Initialize payment/tax type from API data
        if (data != null) {
          final pt = data['paymentType']?.toString();
          if (pt != null && pt.isNotEmpty) _paymentType = pt;
          final tt = data['taxType']?.toString();
          if (tt != null && tt.isNotEmpty) _taxType = tt;
        }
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
        title: 'Purchase Order Details',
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
              : (isTablet && isLandscape)
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(
                            padding:
                                const EdgeInsets.fromLTRB(24, 20, 12, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildOrderDetailsCard(height, width),
                                const SizedBox(height: 16),
                                _buildItemsSection(height, width),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                        Container(width: 1, color: Colors.grey.shade200),
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            padding:
                                const EdgeInsets.fromLTRB(12, 20, 24, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPaymentTypeSection(width, height),
                                const SizedBox(height: 16),
                                _buildTaxTypeSection(width, height),
                                const SizedBox(height: 16),
                                _buildTotalSummary(height, width),
                                const SizedBox(height: 16),
                                _buildActionButtons(context, width, height),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 24 : width * 0.05,
                        vertical: isTablet ? 20 : height * 0.02,
                      ),
                      child: Column(
                        spacing: height * 0.02,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Order Info Card (Blue Gradient Header + Detail Grid)
                          _buildOrderDetailsCard(height, width),

                          // Items List
                          _buildItemsSection(height, width),

                          // Payment Type Selection
                          _buildPaymentTypeSection(width, height),

                          // Tax Type Selection
                          _buildTaxTypeSection(width, height),

                          // Total Summary
                          _buildTotalSummary(height, width),

                          // Action Buttons
                          _buildActionButtons(context, width, height),

                          SizedBox(height: height * 0.02),
                        ],
                      ),
                    ),
    );
  }

  // ==================== Order Details Card ====================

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

    // Cost = base price before tax (for inclusive) or rate (for exclusive)
    final double cost = (purchaseTaxInclusive && taxPercent > 0)
        ? rate / (1 + taxPercent / 100)
        : rate;

    // CostInc = cost including tax
    final double costInc = cost * (1 + taxPercent / 100);

    // Gross = cost × quantity
    final double gross = cost * quantity;

    // Discount Amount = gross × (discountPercent / 100)
    final double discountAmount = gross * (discountPercent / 100);

    // Taxable Amount = gross - discount
    final double taxableAmount = gross - discountAmount;

    // Tax Amount = taxable × (taxPercent / 100)
    final double taxAmount = taxableAmount * (taxPercent / 100);

    // Line Total = taxable + tax
    final double lineTotal = taxableAmount + taxAmount;

    // SGST / CGST / IGST split
    final String taxType = (item['taxType'] ?? _taxType).toString();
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
    double totalSgst = 0;
    double totalCgst = 0;
    double totalIgst = 0;

    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final double quantity = _toDouble(item['quantity']);
      final double cost = _toDouble(item['cost']);
      final double gross = cost * quantity;
      subTotal += gross;
      totalDiscount += _toDouble(item['discountAmount']);
      totalTax += _toDouble(item['taxAmount']);
      totalSgst += _toDouble(item['sgstAmount']);
      totalCgst += _toDouble(item['cgstAmount']);
      totalIgst += _toDouble(item['igstAmount']);
    }

    _orderData!['subTotal'] = subTotal;
    _orderData!['taxAmount'] = totalTax;
    _orderData!['discountAmount'] = totalDiscount;
    _orderData!['grandTotal'] = subTotal - totalDiscount + totalTax;
    _orderData!['sgstAmount'] = totalSgst;
    _orderData!['cgstAmount'] = totalCgst;
    _orderData!['igstAmount'] = totalIgst;
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  Future<void> _deleteItem(int index) async {
    final items = _orderData?['purchaseOrderItems'] as List?;
    if (items == null || index >= items.length) return;

    final item = items[index] as Map<String, dynamic>;
    final itemId = item['purchaseOrderItemId'];
    final itemName = item['itemName'] ?? 'this item';

    // Confirm delete
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            const SizedBox(width: 8),
            AppText(
              text: 'Delete Item',
              style: appTextStyle(18, FontWeight.w700, Colors.red),
            ),
          ],
        ),
        content: AppText(
          text: 'Are you sure you want to delete "$itemName"?',
          style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
          maxLines: null,
          overflow: TextOverflow.visible,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: AppText(
              text: 'Cancel',
              style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: AppText(
              text: 'Delete',
              style: appTextStyle(14, FontWeight.w600, Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (itemId != null && itemId != 0) {
      // Call API to delete on server
      final controller = Provider.of<PurchaseOrderController>(
        context,
        listen: false,
      );
      final success = await controller.deletePurchaseOrderItem(
        context: context,
        purchaseOrderItemId: itemId,
      );
      if (!mounted) return;
      if (!success) {
        NotifySnackBar.show(
          controller.errorMessage ?? 'Failed to delete item',
        );
        return;
      }
    }

    // Remove from local state and recalculate
    setState(() {
      items.removeAt(index);
      _recalculateTotals();
    });

    NotifySnackBar.show('Item deleted successfully', SnackBarType.Success);

    // If no items left, go back
    if (items.isEmpty && mounted) {
      Navigator.pop(context);
    }
  }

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
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    if (imageUrl.startsWith('/')) {
      return '${ApiEndpoint.baseUrl}$imageUrl';
    }
    return '${ApiEndpoint.baseUrl}/$imageUrl';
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
              const SizedBox(width: 8),
              // Delete Button
              GestureDetector(
                onTap: () => _deleteItem(index),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: Colors.red,
                  ),
                ),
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
                    _buildInfoRow(
                      'Cost',
                      '₹${_fmtNum(cost)}',
                      Colors.black,
                    ),
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      'Cost Inc',
                      '₹${_fmtNum(costInc)}',
                      Colors.black,
                    ),
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      'Gross',
                      '₹${_fmtNum(gross)}',
                      Colors.black,
                    ),
                  ],
                ),
              ),
              // Right Side - GST, Tax Amount, Discount, Total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildInfoRow(
                      'GST',
                      '${_fmtPercent(taxPercent)}%',
                      Colors.black,
                      alignEnd: true,
                    ),
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      'Tax Amount',
                      '₹${_fmtNum(taxAmount)}',
                      Colors.black,
                      alignEnd: true,
                    ),
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      'Discount',
                      '₹${_fmtNum(discountAmount)}',
                      Colors.red,
                      alignEnd: true,
                    ),
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      'Total',
                      '₹${_fmtNum(lineTotal)}',
                      Colors.green.shade700,
                      alignEnd: true,
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Serial Numbers Section (only for serialNumberAvailable items)
          if (item['serialNumberAvailable'] == true)
            _buildSerialNumbersSection(item, index),
        ],
      ),
    );
  }

  /// Returns or resizes the list of TextEditingControllers for a cart item's serial numbers.
  List<TextEditingController> _getSerialControllers(int index, int qty) {
    if (!_serialControllers.containsKey(index)) {
      _serialControllers[index] = [];
    }
    final list = _serialControllers[index]!;
    while (list.length < qty) {
      list.add(TextEditingController());
    }
    while (list.length > qty) {
      list.last.dispose();
      list.removeLast();
    }
    return list;
  }

  Widget _buildSerialNumbersSection(Map<String, dynamic> item, int index) {
    final qty = (_toDouble(item['quantity'])).toInt().clamp(1, 999);
    final expanded = _serialExpanded[index] ?? false;
    final controllers = _getSerialControllers(index, qty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 20, thickness: 1),
        // Header row
        InkWell(
          onTap: () {
            setState(() {
              _serialExpanded[index] = !expanded;
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Serial Numbers',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Qty $qty',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Expanded: serial number text fields
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: List.generate(qty, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: controllers[i],
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      hintText: 'Serial #${i + 1}',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: AppColors.hintTextColor,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '${i + 1}.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mediumGrey,
                          ),
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 250),
        ),
      ],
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
          _buildSummaryRow(
            "Sub Total",
            "₹${_fmtNum(subTotal)}",
          ),
          SizedBox(height: height * 0.01),
          _buildSummaryRow(
            "Discount",
            "-₹${_fmtNum(discountAmount)}",
            valueColor: Colors.red,
          ),
          SizedBox(height: height * 0.01),
          _buildSummaryRow(
            "Tax Amount",
            "₹${_fmtNum(taxAmount)}",
          ),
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

  // ==================== Action Buttons ====================

  Widget _buildPaymentTypeSection(double width, double height) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.payment_rounded,
              size: 18,
              color: Colors.green.shade600,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Payment:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTogglePill(
                  label: 'Cash',
                  isSelected: _paymentType == 'Cash',
                  onTap: () => setState(() => _paymentType = 'Cash'),
                ),
                _buildTogglePill(
                  label: 'Credit',
                  isSelected: _paymentType == 'Credit',
                  onTap: () => setState(() => _paymentType = 'Credit'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaxTypeSection(double width, double height) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 20,
            color: AppColors.primaryBlueColor,
          ),
          const SizedBox(width: 10),
          Text(
            'Tax:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTogglePill(
                  label: 'GST',
                  isSelected: _taxType == 'GST',
                  onTap: () => setState(() => _taxType = 'GST'),
                ),
                _buildTogglePill(
                  label: 'IGST',
                  isSelected: _taxType == 'IGST',
                  onTap: () => setState(() => _taxType = 'IGST'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    double width,
    double height,
  ) {
    return Row(
      children: [
        // Share Button
        Expanded(
          child: GestureDetector(
            onTap: () => _sharePurchaseOrder(),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: height * 0.018),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryBlueColor, width: 1.5),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.share, size: 18, color: AppColors.primaryBlueColor),
                    const SizedBox(width: 6),
                    AppText(
                      text: "Share",
                      style: appTextStyle(15, FontWeight.w700, AppColors.primaryBlueColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: width * 0.03),
        // Convert to Purchase Button
        Expanded(
          child: Builder(builder: (context) {
            final isConverted = (_orderData?['convertedToPurchaseId'] != null &&
                _orderData!['convertedToPurchaseId'] != 0) ||
                (_orderData?['isConverted'] == true);
            return GestureDetector(
              onTap: isConverted ? null : () => _convertToPurchase(),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: height * 0.018),
                decoration: BoxDecoration(
                  color: isConverted ? Colors.grey.shade400 : AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isConverted
                      ? []
                      : [
                          BoxShadow(
                            color: AppColors.primaryBlueColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Center(
                  child: AppText(
                    text: isConverted ? "Already Converted" : "Convert to Purchase",
                    style: appTextStyle(15, FontWeight.w700, Colors.white),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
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

  // ==================== Share Purchase Order ====================

  Future<void> _sharePurchaseOrder() async {
    if (_orderData == null) return;

    _sharePhoneController.clear();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildShareOptionsSheet(),
    );
  }

  Widget _buildShareOptionsSheet() {
    final vendorName = _orderData?['vendorName']?.toString().trim();
    final isNoVendor = vendorName == null || vendorName.isEmpty;

    return StatefulBuilder(
      builder: (context, setSheetState) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            reverse: true,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    text: 'Share Purchase Order',
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    text: isNoVendor
                        ? 'Share Purchase Order'
                        : 'Share with ${vendorName.capitalizeFirst()}',
                    style: appTextStyle(
                      13,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: Colors.grey.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          color: AppColors.mediumGrey,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _sharePhoneController,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            autofocus: false,
                            decoration: InputDecoration(
                              hintText: 'Enter phone number',
                              hintStyle: appTextStyle(
                                14,
                                FontWeight.w400,
                                AppColors.hintTextColor,
                              ),
                              border: InputBorder.none,
                              counterText: '',
                            ),
                            style: appTextStyle(
                              14,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.chat,
                          label: 'WhatsApp',
                          color: const Color(0xFF25D366),
                          onTap: () {
                            final phone =
                                _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaWhatsApp(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.sms_outlined,
                          label: 'SMS',
                          color: Colors.blue,
                          onTap: () {
                            final phone =
                                _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaSMS(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          color: Colors.red,
                          onTap: () {
                            Navigator.pop(context);
                            _shareViaEmail();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.picture_as_pdf,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                    title: AppText(
                      text: 'Share PDF',
                      style: appTextStyle(
                        15,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    subtitle: AppText(
                      text: 'Share purchase order as PDF attachment',
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      _shareAsPdf();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShareOptionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            AppText(
              text: label,
              style: appTextStyle(12, FontWeight.w600, color),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== Message & PDF Generation ====================

  String _generatePurchaseOrderMessage() {
    if (_orderData == null) return '';

    final orderNumber = _orderData!['orderNumber'] ?? 'N/A';
    final vendorName = _orderData!['vendorName'] ?? 'N/A';
    final branchName = _orderData!['branchName'] ?? 'N/A';
    final subTotal = _orderData!['subTotal'] ?? 0.0;
    final discountAmount = _orderData!['discountAmount'] ?? 0.0;
    final taxAmount = _orderData!['taxAmount'] ?? 0.0;
    final grandTotal = _orderData!['grandTotal'] ?? 0.0;

    String formattedDate = 'N/A';
    final orderDate = _orderData!['orderDate'];
    if (orderDate != null) {
      try {
        final dt = DateTime.parse(orderDate.toString());
        formattedDate = DateFormat('dd MMM yyyy').format(dt);
      } catch (_) {
        formattedDate = orderDate.toString();
      }
    }

    final items = (_orderData!['purchaseOrderItems'] as List?) ?? [];

    final buffer = StringBuffer();
    buffer.writeln('PURCHASE ORDER');
    buffer.writeln('Order #$orderNumber');
    buffer.writeln('Date: $formattedDate');
    buffer.writeln('Vendor: $vendorName');
    buffer.writeln('Branch: $branchName');
    buffer.writeln('');
    buffer.writeln('Items:');

    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final baseName = item['itemName'] ?? item['productName'] ?? 'Item';
      final variantName = item['variantName'];
      final name = (variantName != null && variantName.toString().isNotEmpty)
          ? '$baseName ($variantName)'
          : baseName.toString();
      final qty = item['quantity'] ?? 0;
      final lineTotal = item['lineTotal'] ?? item['grandTotal'] ?? 0;
      buffer.writeln('$name x$qty - Rs.${_fmtNum(lineTotal)}');
    }

    buffer.writeln('');
    buffer.writeln('Sub Total: Rs.${_fmtNum(subTotal)}');
    if (_toDouble(discountAmount) > 0) {
      buffer.writeln('Discount: -Rs.${_fmtNum(discountAmount)}');
    }
    if (_toDouble(taxAmount) > 0) {
      buffer.writeln('Tax: Rs.${_fmtNum(taxAmount)}');
    }
    buffer.writeln('Grand Total: Rs.${_fmtNum(grandTotal)}');
    buffer.writeln('');
    buffer.writeln('Thank you!');

    return buffer.toString();
  }

  Future<pw.Document> _generatePdfDocument() async {
    final pdf = pw.Document();
    if (_orderData == null) return pdf;

    // Load Noto Sans font that supports the Rupee symbol (₹)
    final ttfRegular = await PdfGoogleFonts.notoSansRegular();
    final ttfBold = await PdfGoogleFonts.notoSansBold();

    final orderNumber = (_orderData!['orderNumber'] ?? 'N/A').toString();
    final vendorName = (_orderData!['vendorName'] ?? 'N/A').toString();
    final branchName = (_orderData!['branchName'] ?? 'N/A').toString();
    final subTotal = _toDouble(_orderData!['subTotal']);
    final discountAmount = _toDouble(_orderData!['discountAmount']);
    final taxAmount = _toDouble(_orderData!['taxAmount']);
    final grandTotal = _toDouble(_orderData!['grandTotal']);

    String formattedDate = 'N/A';
    final orderDate = _orderData!['orderDate'];
    if (orderDate != null) {
      try {
        final dt = DateTime.parse(orderDate.toString());
        formattedDate = DateFormat('dd MMM yyyy').format(dt);
      } catch (_) {
        formattedDate = orderDate.toString();
      }
    }

    final items = (_orderData!['purchaseOrderItems'] as List?) ?? [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'PURCHASE ORDER',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Divider(thickness: 2),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Order #: $orderNumber',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Branch: $branchName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Date: $formattedDate'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Vendor: $vendorName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Payment: $_paymentType'),
                  pw.SizedBox(height: 4),
                  pw.Text('Tax Type: $_taxType'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'ORDER ITEMS',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey),
            columnWidths: {
              0: const pw.FlexColumnWidth(0.8),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(1.2),
              3: const pw.FlexColumnWidth(1.5),
              4: const pw.FlexColumnWidth(1.5),
              5: const pw.FlexColumnWidth(1.8),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _pdfTableCell('#', isHeader: true),
                  _pdfTableCell('Item', isHeader: true),
                  _pdfTableCell('Qty', isHeader: true),
                  _pdfTableCell('Rate', isHeader: true),
                  _pdfTableCell('Tax %', isHeader: true),
                  _pdfTableCell('Amount', isHeader: true),
                ],
              ),
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value as Map<String, dynamic>;
                final baseName = (item['itemName'] ?? item['productName'] ?? 'Unknown Item').toString();
                final variantName = item['variantName'];
                final itemName = (variantName != null &&
                        variantName.toString().isNotEmpty)
                    ? '$baseName ($variantName)'
                    : baseName;
                final quantity = item['quantity'] ?? 0;
                final rate = _toDouble(item['rate']);
                final taxPercent = _toDouble(item['taxPercent']);
                final lineTotal = _toDouble(item['lineTotal'] ?? item['grandTotal']);

                return pw.TableRow(
                  children: [
                    _pdfTableCell('${index + 1}'),
                    _pdfTableCell(itemName),
                    _pdfTableCell('$quantity'),
                    _pdfTableCell('₹${rate.toStringAsFixed(2)}'),
                    _pdfTableCell('${taxPercent.toStringAsFixed(1)}%'),
                    _pdfTableCell('₹${lineTotal.toStringAsFixed(2)}'),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 250,
              child: pw.Column(
                children: [
                  pw.Divider(),
                  _pdfSummaryRow(
                    'Sub Total',
                    '₹${subTotal.toStringAsFixed(2)}',
                  ),
                  if (discountAmount > 0)
                    _pdfSummaryRow(
                      'Discount',
                      '-₹${discountAmount.toStringAsFixed(2)}',
                    ),
                  _pdfSummaryRow(
                    'Tax Amount',
                    '₹${taxAmount.toStringAsFixed(2)}',
                  ),
                  pw.Divider(),
                  _pdfSummaryRow(
                    'Grand Total',
                    '₹${grandTotal.toStringAsFixed(2)}',
                    isBold: true,
                  ),
                  pw.Divider(),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 30),
          pw.Center(
            child: pw.Text(
              'Thank you for your business!',
              style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
            ),
          ),
        ],
      ),
    );

    return pdf;
  }

  pw.Widget _pdfTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight:
              isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: isHeader ? 10 : 9,
        ),
      ),
    );
  }

  pw.Widget _pdfSummaryRow(
    String label,
    String value, {
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight:
                  isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight:
                  isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<File> _generatePdfFile() async {
    final pdf = await _generatePdfDocument();
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final orderNumber = _orderData?['orderNumber'] ?? 'N_A';
    final file = File('${dir.path}/purchase_order_$orderNumber.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  // ==================== Share Methods ====================

  Future<void> _shareViaWhatsApp(String phoneNumber) async {
    if (phoneNumber.isEmpty) {
      _showErrorSnackBar('Please enter a phone number');
      return;
    }

    String formattedPhone =
        phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.length == 10) {
      formattedPhone = '91$formattedPhone';
    }

    final message = _generatePurchaseOrderMessage();
    final encodedMessage = Uri.encodeComponent(message);

    final urlFormats = [
      'https://wa.me/$formattedPhone?text=$encodedMessage',
      'whatsapp://send?phone=$formattedPhone&text=$encodedMessage',
      'https://api.whatsapp.com/send?phone=$formattedPhone&text=$encodedMessage',
    ];

    for (final urlString in urlFormats) {
      try {
        final uri = Uri.parse(urlString);
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      } catch (_) {
        continue;
      }
    }

    _showErrorSnackBar('WhatsApp not available. Using general share...');
    await Future.delayed(const Duration(milliseconds: 500));
    final orderNumber = _orderData?['orderNumber'] ?? '';
    await Share.share(
      message,
      subject: 'Purchase Order #$orderNumber',
    );
  }

  Future<void> _shareViaSMS(String phoneNumber) async {
    final message = _generatePurchaseOrderMessage();

    try {
      final Uri smsUri;
      if (phoneNumber.isNotEmpty) {
        if (Platform.isIOS) {
          smsUri = Uri(
            scheme: 'sms',
            path: phoneNumber,
            queryParameters: {'body': message},
          );
        } else {
          smsUri = Uri.parse(
            'smsto:$phoneNumber?body=${Uri.encodeComponent(message)}',
          );
        }
      } else {
        smsUri =
            Uri.parse('smsto:?body=${Uri.encodeComponent(message)}');
      }

      final launched = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        await Share.share(message, subject: 'Purchase Order');
      }
    } catch (e) {
      await Share.share(message, subject: 'Purchase Order');
    }
  }

  Future<void> _shareViaEmail() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final orderNumber = _orderData?['orderNumber'] ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Purchase Order #$orderNumber',
        text: 'Please find the purchase order document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Could not share purchase order');
    }
  }

  Future<void> _shareAsPdf() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final orderNumber = _orderData?['orderNumber'] ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Purchase Order #$orderNumber',
        text: 'Please find the purchase order document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Error sharing purchase order: $e');
    }
  }

  Rect _getShareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return Rect.zero;
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            AppText(
              text: message,
              style: appTextStyle(
                14,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildTogglePill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Future<void> _convertToPurchase() async {
    if (_orderData == null) return;

    final controller = Provider.of<PurchaseOrderController>(
      context,
      listen: false,
    );

    // Build purchaseOrderItems from current (edited) items
    final items = _orderData!['purchaseOrderItems'] as List? ?? [];

    // Validate serial numbers for items that require them
    for (int i = 0; i < items.length; i++) {
      final map = items[i] as Map<String, dynamic>;
      if (map['serialNumberAvailable'] == true) {
        final qty = (_toDouble(map['quantity'])).toInt().clamp(1, 999);
        final controllers = _serialControllers[i];
        if (controllers == null || controllers.length < qty) {
          NotifySnackBar.show(
            'Please enter serial numbers for "${map['itemName']}"',
          );
          // Expand the serial section for the user
          setState(() {
            _serialExpanded[i] = true;
          });
          return;
        }
        for (int j = 0; j < qty; j++) {
          if (controllers[j].text.trim().isEmpty) {
            NotifySnackBar.show(
              'Please enter Serial #${j + 1} for "${map['itemName']}"',
            );
            setState(() {
              _serialExpanded[i] = true;
            });
            return;
          }
        }
      }
    }

    final purchaseOrderItems = items.asMap().entries.map((entry) {
      final index = entry.key;
      final map = entry.value as Map<String, dynamic>;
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
      // Only include variantId if it's a valid (non-zero) value
      final variantId = map['variantId'];
      if (variantId != null && variantId != 0) {
        purchaseItem['variantId'] = variantId;
      }
      // Include serial numbers for serial-enabled items
      if (map['serialNumberAvailable'] == true) {
        final qty = (_toDouble(map['quantity'])).toInt().clamp(1, 999);
        final controllers = _serialControllers[index];
        if (controllers != null && controllers.isNotEmpty) {
          purchaseItem['serialNumbers'] = controllers
              .take(qty)
              .map((c) => c.text.trim())
              .where((s) => s.isNotEmpty)
              .toList();
        }
      }
      return purchaseItem;
    }).toList();

    final body = {
      'branchId': _orderData!['branchId'] ?? 0,
      'vendorId': _orderData!['vendorId'] ?? 0,
      'orderDate': _orderData!['orderDate'] ?? DateTime.now().toIso8601String(),
      'subTotal': _orderData!['subTotal'] ?? 0,
      'taxAmount': _orderData!['taxAmount'] ?? 0,
      'discountAmount': _orderData!['discountAmount'] ?? 0,
      'grandTotal': _orderData!['grandTotal'] ?? 0,
      'paymentType': _paymentType,
      'taxType': _taxType,
      'remarks': _orderData!['remarks'] ?? '',
      'purchaseOrderItems': purchaseOrderItems,
    };

    final success = await controller.convertToPurchase(
      context: context,
      orderId: widget.purchaseOrderId,
      body: body,
    );

    if (!mounted) return;

    if (success) {
      NotifySnackBar.show(
        'Purchase Order converted to Purchase successfully!',
        SnackBarType.Success,
      );
      Navigator.pop(context);
    } else {
      NotifySnackBar.show(
        controller.errorMessage ?? 'Failed to convert to Purchase',
      );
    }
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
