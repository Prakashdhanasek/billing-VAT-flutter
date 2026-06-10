import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetPurchaseEntry_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class ProductDetailsScreen extends StatefulWidget {
  final GetAllPurchaseEntry purchaseEntry;

  const ProductDetailsScreen({super.key, required this.purchaseEntry});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    final purchaseEntry = widget.purchaseEntry;

    // Content padding helpers
    final hPad = isTablet ? (isLandscape ? 28.0 : 32.0) : width * 0.045;
    final vPad = isTablet ? 22.0 : height * 0.018;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: CustomAppBar(
        title: 'Purchase Details',
        showBackButton: true,
        centerTitle: true,
      ),
      body: isTablet && isLandscape
          // ── Tablet Landscape: 2-panel layout ──
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left panel: Invoice header + Total + Actions
                Expanded(
                  flex: 4,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(hPad, vPad, 14, vPad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInvoiceDetailsCard(height, width, purchaseEntry, isTablet: isTablet),
                        const SizedBox(height: 16),
                        _buildTotalSummary(height, width, purchaseEntry, isTablet: isTablet),
                        const SizedBox(height: 16),
                        _buildActionButtons(context, width, height, isTablet: isTablet, isLandscape: isLandscape),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                // Vertical divider
                Container(width: 1, color: Colors.grey.shade200),
                // Right panel: Items list
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(14, vPad, hPad, vPad),
                    child: _buildItemsSection(height, width, purchaseEntry, isTablet: isTablet, isLandscape: isLandscape),
                  ),
                ),
              ],
            )
          // ── Mobile / Tablet Portrait ──
          : Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 820 : double.infinity),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInvoiceDetailsCard(height, width, purchaseEntry, isTablet: isTablet),
                      SizedBox(height: isTablet ? 18 : 14),
                      _buildItemsSection(height, width, purchaseEntry, isTablet: isTablet, isLandscape: isLandscape),
                      SizedBox(height: isTablet ? 18 : 14),
                      _buildTotalSummary(height, width, purchaseEntry, isTablet: isTablet),
                      SizedBox(height: isTablet ? 18 : 14),
                      _buildActionButtons(context, width, height, isTablet: isTablet, isLandscape: isLandscape),
                      SizedBox(height: isTablet ? 24 : 16),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    double width,
    double height, {
    bool isTablet = false,
    bool isLandscape = false,
  }) {
    final double btnPadV = isTablet ? (isLandscape ? 14 : 16) : height * 0.017;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _printPurchaseEntry(),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: btnPadV),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.print, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    AppText(
                      text: "Print",
                      style: appTextStyle(15, FontWeight.w700, Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: isTablet ? 14 : width * 0.03),
        Expanded(
          child: GestureDetector(
            onTap: () => _sharePurchaseEntry(),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: btnPadV),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.shade600, width: 1.8),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.share, color: Colors.green.shade600, size: 20),
                    const SizedBox(width: 8),
                    AppText(
                      text: "Share",
                      style: appTextStyle(15, FontWeight.w700, Colors.green.shade600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceDetailsCard(
    double height,
    double width,
    GetAllPurchaseEntry purchaseEntry, {
    bool isTablet = false,
  }) {
    final double innerPad = isTablet ? 18.0 : width * 0.04;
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
          // Header with Invoice Number
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(innerPad),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryBlueColor,
                  AppColors.primaryBlueColor.withOpacity(0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_long, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        AppText(
                          text: purchaseEntry.invoiceNumber ?? 'N/A',
                          style: appTextStyle(
                            15,
                            FontWeight.w700,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today,
                            color: Colors.white,
                            size: 12,
                          ),
                          SizedBox(width: 4),
                          AppText(
                            text: purchaseEntry.invoiceDate != null
                                ? DateFormat(
                                    'dd MMM yyyy',
                                  ).format(purchaseEntry.invoiceDate!)
                                : 'N/A',
                            style: appTextStyle(
                              11,
                              FontWeight.w600,
                              Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Details Grid
          Padding(
            padding: EdgeInsets.all(innerPad),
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
                        value: (purchaseEntry.vendorName?.isEmpty ?? true)
                            ? 'N/A'
                            : purchaseEntry.vendorName!.capitalizeFirst(),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.business,
                        iconColor: Colors.teal,
                        label: 'Branch',
                        value: purchaseEntry.branchName?.isNotEmpty == true
                            ? purchaseEntry.branchName!
                            : 'N/A',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),

                // Row 2: Payment & GST Type
                Row(
                  children: [
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.payment,
                        iconColor: Colors.green,
                        label: 'Payment',
                        value: purchaseEntry.paymentType ?? 'N/A',
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.percent,
                        iconColor: Colors.orange,
                        label: 'GST Type',
                        value: purchaseEntry.taxType ?? 'N/A',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),

                // Row 3: Batch & Created By
                Row(
                  children: [
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.inventory_2,
                        iconColor: Colors.indigo,
                        label: 'Batch No',
                        value: purchaseEntry.batchNo ?? 'N/A',
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildIconDetailItem(
                        icon: Icons.person,
                        iconColor: Colors.blue,
                        label: 'Created By',
                        value:
                            purchaseEntry.createdByUserName?.isNotEmpty == true
                            ? purchaseEntry.createdByUserName!.capitalizeFirst()
                            : 'N/A',
                      ),
                    ),
                  ],
                ),

                // Remarks (if available)
                if (purchaseEntry.remarks != null &&
                    purchaseEntry.remarks!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.note, color: Colors.amber[700], size: 16),
                        const SizedBox(width: 8),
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
                              SizedBox(height: 2),
                              AppText(
                                text: purchaseEntry.remarks!,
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

  Widget _buildIconDetailItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          SizedBox(width: 8),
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

  Widget _buildItemsSection(
    double height,
    double width,
    GetAllPurchaseEntry purchaseEntry, {
    bool isTablet = false,
    bool isLandscape = false,
  }) {
    final items = purchaseEntry.purchaseItems ?? [];
    final double innerPad = isTablet ? 18.0 : 14.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(innerPad),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100, width: 1),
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
          // Section header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.shopping_bag_outlined,
                    color: AppColors.primaryBlueColor, size: isTablet ? 20 : 18),
              ),
              const SizedBox(width: 10),
              AppText(
                text: "Purchase Items",
                style: appTextStyle(isTablet ? 17 : 15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: AppText(
                  text: '${items.length} ${items.length == 1 ? "item" : "items"}',
                  style: appTextStyle(isTablet ? 12 : 11, FontWeight.w600, Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.grey.shade100, height: 1),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: AppText(
                  text: "No items found",
                  style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                ),
              ),
            )
          else
            // On tablet (especially landscape right panel), show 2-column grid
            (isTablet && !isLandscape && items.length > 1)
                ? _buildItemsGrid(height, width, items, isTablet)
                : Column(
                    children: items.asMap().entries.map((e) =>
                      _buildItemCard(height, width, e.value, e.key + 1, isTablet)
                    ).toList(),
                  ),
        ],
      ),
    );
  }

  Widget _buildItemsGrid(double height, double width, List<PurchaseItem> items, bool isTablet) {
    // 2-column grid for tablet portrait with many items
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final item1 = items[i];
      final item2 = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildItemCard(height, width, item1, i + 1, isTablet)),
            const SizedBox(width: 12),
            Expanded(
              child: item2 != null
                  ? _buildItemCard(height, width, item2, i + 2, isTablet)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < items.length) const SizedBox(height: 0);
    }
    return Column(children: rows);
  }

  Widget _buildItemCard(double height, double width, PurchaseItem item, int index, bool isTablet) {
    final hasReturn = (item.returnedQuantity ?? 0) > 0;
    final isFullyReturned =
        (item.returnedQuantity ?? 0) >= (item.quantity ?? 0) &&
        (item.quantity ?? 0) > 0;
    final displayName =
        (item.variantName != null && item.variantName!.isNotEmpty)
        ? '${item.itemName?.capitalizeFirst() ?? 'N/A'} · ${item.variantName!.capitalizeFirst()}'
        : item.itemName?.capitalizeFirst() ?? 'N/A';
    final imageUrl = _buildImageUrl(item.itemImageUrl);
    final double imgSize = isTablet ? 72.0 : 60.0;
    final bool taxInclusive = item.purchaseTaxInclusive ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasReturn ? Colors.orange.withOpacity(0.3) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top section: Image + Info ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item image with index badge
                Stack(
                  children: [
                    _buildItemImage(imageUrl, imgSize),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(8),
                            bottomRight: Radius.circular(8),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$index',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                // Item details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Item name + line total on same row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppText(
                              text: displayName,
                              style: appTextStyle(
                                isTablet ? 14 : 13,
                                FontWeight.w700,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AppText(
                              text: '₹${(item.lineTotal ?? 0).toStringAsFixed(2)}',
                              style: appTextStyle(isTablet ? 13 : 12, FontWeight.w700, Colors.green[700]!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Badges row
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (item.itemCode != null && item.itemCode!.isNotEmpty)
                            _buildBadge('# ${item.itemCode!}', Colors.blueGrey, filled: false),
                          _buildBadge(
                            taxInclusive ? 'Tax Incl.' : 'Tax Excl.',
                            taxInclusive ? Colors.purple : Colors.orange,
                          ),
                          if (isFullyReturned)
                            _buildBadge('Fully Returned', Colors.red),
                          if (hasReturn && !isFullyReturned)
                            _buildBadge('Partial Return', Colors.orange),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Stats grid ──
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8FC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Row(
              children: [
                _buildStatCell(
                  Icons.shopping_bag_outlined,
                  'Qty',
                  '${item.quantity ?? 0}',
                  AppColors.primaryBlueColor,
                ),
                _buildStatDivider(),
                _buildStatCell(
                  Icons.currency_rupee,
                  'Rate',
                  '₹${(item.rate ?? 0).toStringAsFixed(2)}',
                  Colors.teal,
                ),
                _buildStatDivider(),
                _buildStatCell(
                  Icons.receipt_outlined,
                  'Tax ${(item.taxPercent ?? 0).toStringAsFixed(0)}%',
                  '₹${(item.taxAmount ?? 0).toStringAsFixed(2)}',
                  Colors.green,
                ),
                _buildStatDivider(),
                _buildStatCell(
                  Icons.discount_outlined,
                  'Disc ${(item.discountPercent ?? 0).toStringAsFixed(0)}%',
                  '₹${(item.discountAmount ?? 0).toStringAsFixed(2)}',
                  Colors.red,
                ),
              ],
            ),
          ),

          // ── Return info ──
          if (hasReturn)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.assignment_return, size: 14, color: Colors.orange[700]),
                  const SizedBox(width: 6),
                  AppText(
                    text: 'Returned:',
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(width: 4),
                  AppText(
                    text: '${item.returnedQuantity ?? 0}',
                    style: appTextStyle(12, FontWeight.w700, Colors.orange[700]!),
                  ),
                  const Spacer(),
                  Icon(Icons.check_circle_outline, size: 14, color: Colors.green[600]),
                  const SizedBox(width: 6),
                  AppText(
                    text: 'Available:',
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(width: 4),
                  AppText(
                    text: '${(item.quantity ?? 0) - (item.returnedQuantity ?? 0)}',
                    style: appTextStyle(12, FontWeight.w700, Colors.green[600]!),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, {bool filled = true}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? color.withOpacity(0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: filled ? null : Border.all(color: color.withOpacity(0.3)),
      ),
      child: AppText(
        text: text,
        style: appTextStyle(9, FontWeight.w600, color.withOpacity(0.85)),
      ),
    );
  }

  Widget _buildStatCell(IconData icon, String label, String value, Color color) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 4),
          AppText(
            text: label,
            style: appTextStyle(9, FontWeight.w500, AppColors.mediumGrey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          AppText(
            text: value,
            style: appTextStyle(11, FontWeight.w700, color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(width: 1, height: 36, color: Colors.grey.shade200);
  }

  Widget _buildItemImage(String imageUrl, double size) {
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.12)),
      ),
      child: Icon(
        Icons.inventory_2_outlined,
        color: AppColors.primaryBlueColor.withOpacity(0.4),
        size: size * 0.4,
      ),
    );

    if (imageUrl.isEmpty) return placeholder;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _isLocalFile(imageUrl)
            ? Image.file(
                File(imageUrl),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => placeholder,
              )
            : FutureBuilder<FileInfo?>(
                future: DefaultCacheManager().getFileFromCache(imageUrl),
                builder: (context, snapshot) {
                  final file = snapshot.data?.file;
                  if (file != null && file.existsSync()) {
                    return Image.file(
                      file,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => placeholder,
                    );
                  }
                  return CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: Colors.grey.shade50,
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryBlueColor.withOpacity(0.4),
                          ),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => placeholder,
                  );
                },
              ),
      ),
    );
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

  String _buildImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    // Local file path — return as-is, handled by Image.file in _buildItemImage
    if (_isLocalFile(imageUrl)) return imageUrl;
    if (imageUrl.startsWith('/')) {
      return '${ApiEndpoint.baseUrl}$imageUrl';
    }
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  Widget _buildTotalSummary(
    double height,
    double width,
    GetAllPurchaseEntry purchaseEntry, {
    bool isTablet = false,
  }) {
    final items = purchaseEntry.purchaseItems ?? [];
    final hasReturn = items.any((item) => (item.returnedQuantity ?? 0) > 0);
    final double innerPad = isTablet ? 18.0 : 14.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(innerPad),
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
            "₹${(purchaseEntry.subTotal ?? 0).toStringAsFixed(2)}",
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            "Discount",
            "-₹${(purchaseEntry.discountAmount ?? 0).toStringAsFixed(2)}",
            valueColor: Colors.red,
          ),
          const SizedBox(height: 8),
          if ((purchaseEntry.taxType ?? '').toUpperCase() == 'GST') ...[
            _buildSummaryRow(
              "CGST",
              "₹${((purchaseEntry.taxAmount ?? 0) / 2).toStringAsFixed(2)}",
            ),
            const SizedBox(height: 8),
            _buildSummaryRow(
              "SGST",
              "₹${((purchaseEntry.taxAmount ?? 0) / 2).toStringAsFixed(2)}",
            ),
          ] else
            _buildSummaryRow(
              "Tax Amount",
              "₹${(purchaseEntry.taxAmount ?? 0).toStringAsFixed(2)}",
            ),
          if (hasReturn) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              "Return Sub Total",
              "-₹${(purchaseEntry.returnSubTotal ?? 0).toStringAsFixed(2)}",
              valueColor: Colors.orange[700],
            ),
            const SizedBox(height: 8),
            _buildSummaryRow(
              "Return Tax Amount",
              "-₹${(purchaseEntry.returnTaxAmount ?? 0).toStringAsFixed(2)}",
              valueColor: Colors.orange[700],
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryBlueColor, AppColors.primaryBlueColor.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    AppText(
                      text: "Grand Total",
                      style: appTextStyle(15, FontWeight.w700, Colors.white),
                    ),
                  ],
                ),
                AppText(
                  text:
                      "₹${(purchaseEntry.finalGrandTotal ?? purchaseEntry.grandTotal ?? 0).toStringAsFixed(2)}",
                  style: appTextStyle(
                    isTablet ? 18 : 16,
                    FontWeight.w800,
                    Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
        ),
        Flexible(
          child: AppText(
            text: value,
            style: appTextStyle(
              14,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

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

  // PDF Generation
  Future<pw.Document> _generatePdfDocument() async {
    final pdf = pw.Document();
    final purchaseEntry = widget.purchaseEntry;

    // Load Noto Sans font that supports the Rupee symbol (₹)
    final ttfRegular = await PdfGoogleFonts.notoSansRegular();
    final ttfBold = await PdfGoogleFonts.notoSansBold();

    final invoiceNumber = purchaseEntry.invoiceNumber ?? 'N/A';
    final invoiceDate = purchaseEntry.invoiceDate != null
        ? DateFormat('dd MMM yyyy').format(purchaseEntry.invoiceDate!)
        : 'N/A';
    final branchName = purchaseEntry.branchName ?? 'N/A';
    final vendorName = purchaseEntry.vendorName ?? 'N/A';
    final paymentType = purchaseEntry.paymentType ?? 'N/A';
    final gstType = purchaseEntry.taxType ?? 'N/A';
    final createdBy = purchaseEntry.createdByUserName ?? 'N/A';
    final subTotal = purchaseEntry.subTotal ?? 0;
    final taxAmount = purchaseEntry.taxAmount ?? 0;
    final discountAmount = purchaseEntry.discountAmount ?? 0;
    final grandTotal =
        purchaseEntry.finalGrandTotal ?? purchaseEntry.grandTotal ?? 0;
    final items = purchaseEntry.purchaseItems ?? [];

    final hasReturn = items.any((item) => (item.returnedQuantity ?? 0) > 0);
    final returnSubTotal = purchaseEntry.returnSubTotal ?? 0;
    final returnTaxAmount = purchaseEntry.returnTaxAmount ?? 0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        build: (context) => [
          // Header
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'PURCHASE INVOICE',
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

          // Purchase Details
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Invoice #: $invoiceNumber',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Date: $invoiceDate'),
                  pw.SizedBox(height: 4),
                  pw.Text('Branch: $branchName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Payment: $paymentType'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Vendor: $vendorName'),
                  pw.SizedBox(height: 4),
                  pw.Text('GST Type: $gstType'),
                  pw.SizedBox(height: 4),
                  pw.Text('Created By: $createdBy'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Items Table
          pw.Text(
            'PURCHASE ITEMS',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey),
            columnWidths: hasReturn
                ? {
                    0: pw.FlexColumnWidth(0.5),
                    1: pw.FlexColumnWidth(2),
                    2: pw.FlexColumnWidth(0.8),
                    3: pw.FlexColumnWidth(1),
                    4: pw.FlexColumnWidth(0.8),
                    5: pw.FlexColumnWidth(0.8),
                    6: pw.FlexColumnWidth(0.8),
                    7: pw.FlexColumnWidth(1.2),
                  }
                : {
                    0: pw.FlexColumnWidth(0.6),
                    1: pw.FlexColumnWidth(2.5),
                    2: pw.FlexColumnWidth(1),
                    3: pw.FlexColumnWidth(1.2),
                    4: pw.FlexColumnWidth(1),
                    5: pw.FlexColumnWidth(1.2),
                    6: pw.FlexColumnWidth(1.5),
                  },
            children: [
              // Header Row
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: hasReturn
                    ? [
                        _buildTableCell('#', isHeader: true),
                        _buildTableCell('Item', isHeader: true),
                        _buildTableCell('Qty', isHeader: true),
                        _buildTableCell('Rate', isHeader: true),
                        _buildTableCell('Tax%', isHeader: true),
                        _buildTableCell('Returned', isHeader: true),
                        _buildTableCell('Available', isHeader: true),
                        _buildTableCell('Total', isHeader: true),
                      ]
                    : [
                        _buildTableCell('#', isHeader: true),
                        _buildTableCell('Item', isHeader: true),
                        _buildTableCell('Qty', isHeader: true),
                        _buildTableCell('Rate', isHeader: true),
                        _buildTableCell('Tax%', isHeader: true),
                        _buildTableCell('Tax Amt', isHeader: true),
                        _buildTableCell('Total', isHeader: true),
                      ],
              ),
              // Data Rows
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final itemName = item.variantName != null
                    ? '${item.itemName ?? 'Unknown Item'}-${item.variantName}'
                    : item.itemName ?? 'Unknown Item';
                final quantity = item.quantity ?? 0;
                final rate = item.rate ?? 0;
                final taxPercent = item.taxPercent ?? 0;
                final taxAmt = item.taxAmount ?? 0;
                final lineTotal = item.lineTotal ?? 0;
                final returnedQty = item.returnedQuantity ?? 0;
                final availableQty = quantity - returnedQty;

                return pw.TableRow(
                  children: hasReturn
                      ? [
                          _buildTableCell('${index + 1}'),
                          _buildTableCell(itemName),
                          _buildTableCell('$quantity'),
                          _buildTableCell('₹${rate.toStringAsFixed(2)}'),
                          _buildTableCell('${taxPercent.toStringAsFixed(0)}%'),
                          _buildTableCell('$returnedQty'),
                          _buildTableCell('$availableQty'),
                          _buildTableCell('₹${lineTotal.toStringAsFixed(2)}'),
                        ]
                      : [
                          _buildTableCell('${index + 1}'),
                          _buildTableCell(itemName),
                          _buildTableCell('$quantity'),
                          _buildTableCell('₹${rate.toStringAsFixed(2)}'),
                          _buildTableCell('${taxPercent.toStringAsFixed(0)}%'),
                          _buildTableCell('₹${taxAmt.toStringAsFixed(2)}'),
                          _buildTableCell('₹${lineTotal.toStringAsFixed(2)}'),
                        ],
                );
              }).toList(),
            ],
          ),
          pw.SizedBox(height: 20),

          // Total Summary
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 250,
              child: pw.Column(
                children: [
                  pw.Divider(),
                  _buildSummaryRowPdf(
                    'Sub Total',
                    '₹${subTotal.toStringAsFixed(2)}',
                  ),
                  if (gstType.toUpperCase() == 'GST') ...[
                    _buildSummaryRowPdf(
                      'CGST',
                      '₹${(taxAmount / 2).toStringAsFixed(2)}',
                    ),
                    _buildSummaryRowPdf(
                      'SGST',
                      '₹${(taxAmount / 2).toStringAsFixed(2)}',
                    ),
                  ] else
                    _buildSummaryRowPdf(
                      'Tax Amount',
                      '₹${taxAmount.toStringAsFixed(2)}',
                    ),
                  if (hasReturn) ...[
                    _buildSummaryRowPdf(
                      'Return Sub Total',
                      '₹${returnSubTotal.toStringAsFixed(2)}',
                    ),
                    _buildSummaryRowPdf(
                      'Return Tax Amount',
                      '₹${returnTaxAmount.toStringAsFixed(2)}',
                    ),
                  ],
                  if (discountAmount > 0)
                    _buildSummaryRowPdf(
                      'Discount',
                      '-₹${discountAmount.toStringAsFixed(2)}',
                    ),
                  pw.Divider(),
                  _buildSummaryRowPdf(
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

          // Footer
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

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: isHeader ? 10 : 9,
        ),
      ),
    );
  }

  pw.Widget _buildSummaryRowPdf(
    String label,
    String value, {
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printPurchaseEntry() async {
    try {
      final pdf = await _generatePdfDocument();
      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _sharePurchaseEntry() async {
    final purchaseEntry = widget.purchaseEntry;

    try {
      final pdf = await _generatePdfDocument();
      final bytes = await pdf.save();

      // Get temporary directory
      final dir = await getTemporaryDirectory();
      final invoiceNumber = purchaseEntry.invoiceNumber ?? 'purchase';
      final file = File('${dir.path}/purchase_invoice_$invoiceNumber.pdf');

      // Write PDF to file
      await file.writeAsBytes(bytes);

      // Share the file
      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Purchase Invoice #$invoiceNumber',
        text: 'Please find the purchase invoice attached.',
        sharePositionOrigin: box != null
            ? box.localToGlobal(Offset.zero) & box.size
            : Rect.zero,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing purchase entry: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
