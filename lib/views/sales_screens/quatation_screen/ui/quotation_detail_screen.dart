import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/generate_quotation_screen.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/quatation_model/get_quatation_response_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class QuotationDetailScreen extends StatefulWidget {
  final int quotationId;
  final bool isEditMode;

  const QuotationDetailScreen({
    super.key,
    required this.quotationId,
    this.isEditMode = false,
  });

  @override
  State<QuotationDetailScreen> createState() => _QuotationDetailScreenState();
}

class _QuotationDetailScreenState extends State<QuotationDetailScreen> {
  final TextEditingController _sharePhoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LoaderOverlay.show(context);
      context.read<QuatationController>().fetchQuotationDetail(
            context: context,
            id: widget.quotationId,
          );
    });
  }

  @override
  void dispose() {
    _sharePhoneController.dispose();
    super.dispose();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      appBar: CustomAppBar(
        title: widget.isEditMode ? 'Edit Quotation' : 'Quotation Details',
        showBackButton: true,
        centerTitle: true,
      ),
      bottomNavigationBar: _buildBottomBar(width, height),
      body: Consumer<QuatationController>(
        builder: (context, provider, child) {
          if (!provider.isDetailLoading) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              LoaderOverlay.hide();
            });
          }

          final quotation = provider.quotationDetail;

          if (quotation == null && !provider.isDetailLoading) {
            return Center(
              child: AppText(
                text: "No details found",
                style: appTextStyle(
                  14,
                  FontWeight.w600,
                  AppColors.mediumGrey,
                ),
              ),
            );
          }

          if (quotation == null) {
            return SizedBox.shrink();
          }

          if (isTablet && isLandscape) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column: Info + Customer
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildQuotationInfoCard(height, width, quotation),
                        const SizedBox(height: 16),
                        _buildCustomerCard(height, width, quotation),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                // Right column: Items + Total
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildItemsSection(height, width, quotation, provider),
                        const SizedBox(height: 16),
                        _buildTotalSummary(height, width, quotation),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 24 : width * 0.04,
              vertical: isTablet ? 20 : height * 0.015,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Quotation Info Card
                _buildQuotationInfoCard(height, width, quotation),
                SizedBox(height: isTablet ? 16 : height * 0.015),

                // Customer Details Card
                _buildCustomerCard(height, width, quotation),
                SizedBox(height: isTablet ? 16 : height * 0.015),

                // Items Section (POS-Style Editable Cart)
                _buildItemsSection(height, width, quotation, provider),
                SizedBox(height: isTablet ? 16 : height * 0.015),

                // Total Summary
                _buildTotalSummary(height, width, quotation),
                SizedBox(height: isTablet ? 20 : height * 0.02),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===== QUOTATION INFO CARD =====
  Widget _buildQuotationInfoCard(
    double height,
    double width,
    GetQuatationResponseModel quotation,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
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
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.description_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: "Quotation Info",
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: AppText(
                  text: quotation.quotationNo ?? 'N/A',
                  style: appTextStyle(
                    12,
                    FontWeight.w700,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Conversion Status
          if (quotation.isConvertedToSale == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.primaryBlueColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: "Converted to Sale",
                            style: appTextStyle(
                              13,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          if (quotation.convertedAt != null)
                            AppText(
                              text: _formatDate(quotation.convertedAt),
                              style: appTextStyle(
                                11,
                                FontWeight.w500,
                                AppColors.primaryBlueColor.withOpacity(0.7),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _buildInfoRow("Date", _formatDate(quotation.quotationDate)),
          if (quotation.branchName != null &&
              quotation.branchName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildInfoRow("Branch", quotation.branchName!),
          ],
          if (quotation.createdByUserName != null &&
              quotation.createdByUserName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildInfoRow(
              "Created By",
              quotation.createdByUserName!.capitalizeFirst(),
            ),
          ],
          if (quotation.remarks != null &&
              quotation.remarks!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildInfoRow("Remarks", quotation.remarks!),
          ],
        ],
      ),
    );
  }

  // ===== CUSTOMER CARD =====
  Widget _buildCustomerCard(
    double height,
    double width,
    GetQuatationResponseModel quotation,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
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
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: 18,
                  color: Colors.orange.shade700,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: "Customer",
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            "Name",
            (quotation.customerName?.isEmpty ?? true)
                ? "Walk In Customer"
                : quotation.customerName!.capitalizeFirst(),
          ),
          if (quotation.customerMobile != null &&
              quotation.customerMobile!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildInfoRow("Mobile", quotation.customerMobile!),
          ],
          if (quotation.customerEmail != null &&
              quotation.customerEmail!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildInfoRow("Email", quotation.customerEmail!),
          ],
        ],
      ),
    );
  }

  // ===== ITEMS SECTION =====
  Widget _buildItemsSection(
    double height,
    double width,
    GetQuatationResponseModel quotation,
    QuatationController controller,
  ) {
    final items = quotation.items ?? [];
    final isConverted = quotation.isConvertedToSale == true;
    double buttonSize = height < 600 ? 28 : 32;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.hintTextColor.withOpacity(0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.015,
            ),
            child: Row(
              children: [
                AppText(
                  text: "Items (${items.length})",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: "Quantity",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: AppColors.hintTextColor),

          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.all(width * 0.08),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 48,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    text: "No items in this quotation",
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            )
          else
            _buildItemsTable(items, height, width, isConverted, controller, buttonSize),

          SizedBox(height: height * 0.012),
        ],
      ),
    );
  }

  // ===== ITEMS TABLE (shared layout for both open & converted) =====
  Widget _buildItemsTable(
    List<Items> items,
    double height,
    double width,
    bool isConverted,
    QuatationController controller,
    double buttonSize,
  ) {
    return Column(
      children: [
        // Table Header
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.03,
            vertical: height * 0.01,
          ),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: AppText(
                  text: "#",
                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                ),
              ),
              Expanded(
                flex: 4,
                child: AppText(
                  text: "Item",
                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                ),
              ),
              Expanded(
                flex: 2,
                child: AppText(
                  text: "Qty",
                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                flex: 2,
                child: AppText(
                  text: "Tax",
                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                  textAlign: TextAlign.right,
                ),
              ),
              Expanded(
                flex: 3,
                child: AppText(
                  text: "Amount",
                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade200),

        // Table Rows
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (context, index) => Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.03),
            child: CustomPaint(
              size: const Size(double.infinity, 1),
              painter: DashedLinePainter(color: Colors.grey[300]!),
            ),
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            final quantity = item.quantity ?? 0;
            final rate = item.rate ?? 0.0;
            final tax = item.tax ?? 0.0;
            final amount = item.amount ?? 0.0;

            return Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.03,
                vertical: height * 0.012,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Serial number
                      SizedBox(
                        width: 30,
                        child: AppText(
                          text: "${index + 1}",
                          style: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ),
                      // Item name
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: item.itemName?.capitalizeFirst() ?? "N/A",
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: appTextStyle(
                                13,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                            if (item.variantName != null &&
                                item.variantName!.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: AppText(
                                  text: item.variantName!,
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w500,
                                    AppColors.primaryBlueColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Quantity
                      Expanded(
                        flex: 2,
                        child: AppText(
                          text: "$quantity",
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      // Tax
                      Expanded(
                        flex: 2,
                        child: AppText(
                          text: tax > 0 ? "${tax.toStringAsFixed(1)}%" : "-",
                          style: appTextStyle(
                            13,
                            FontWeight.w500,
                            Colors.orange.shade700,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      // Amount
                      Expanded(
                        flex: 3,
                        child: AppText(
                          text: "₹${amount.toStringAsFixed(2)}",
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  // Edit controls (only in edit mode)
                  if (widget.isEditMode) ...[  
                    SizedBox(height: height * 0.008),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (quantity > 1) {
                              controller.updateDetailItemQuantity(
                                  index, quantity - 1);
                            }
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Icon(Icons.remove,
                                  size: 16,
                                  color: AppColors.primaryBlueColor),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: width * 0.03),
                          child: AppText(
                            text: "$quantity",
                            style: appTextStyle(14, FontWeight.w700,
                                AppColors.primaryTextColor),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            controller.updateDetailItemQuantity(
                                index, quantity + 1);
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Icon(Icons.add,
                                  size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                        SizedBox(width: width * 0.04),
                        GestureDetector(
                          onTap: () => _showDeleteConfirmation(
                              context, controller, index, item),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Icon(Icons.delete_outline,
                                  size: 16, color: Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _showDeleteConfirmation(BuildContext context,
      QuatationController controller, int index, Items item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            Text('Remove Item',
                style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Remove "${item.itemName?.capitalizeFirst() ?? "this item"}" from quotation?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: TextStyle(color: AppColors.mediumGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              controller.removeDetailItem(index);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ===== TOTAL SUMMARY =====
  Widget _buildTotalSummary(
    double height,
    double width,
    GetQuatationResponseModel quotation,
  ) {
    final subTotal = quotation.subTotal ?? 0.0;
    final taxAmount = quotation.taxAmount ?? 0.0;
    final grandTotal = quotation.grandTotal ?? 0.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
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
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: 'Summary',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSummaryRow('Subtotal', '₹${subTotal.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _buildSummaryRow('Tax', '₹${taxAmount.toStringAsFixed(2)}'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Colors.grey.shade200),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Grand Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTextColor,
                ),
              ),
              Text(
                '₹${grandTotal.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryBlueColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1D26),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            13,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        Flexible(
          child: AppText(
            text: value,
            style: appTextStyle(
              13,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  // ===== BOTTOM BAR =====
  Widget _buildBottomBar(double width, double height) {
    return Consumer<QuatationController>(
      builder: (context, controller, _) {
        final quotation = controller.quotationDetail;
        final items = quotation?.items ?? [];
        final grandTotal = quotation?.grandTotal ?? 0.0;

        return Container(
          width: width,
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.3),
                offset: const Offset(0, -2),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(
            vertical: height * 0.015,
            horizontal: width * 0.04,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Items & Total Row
              Row(
                children: [
                  AppText(
                    text: "Items:",
                    style: appTextStyle(
                        14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: "${items.length}".padLeft(2, '0'),
                    style: appTextStyle(
                        14, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: width * 0.04),
                  SizedBox(
                    height: 20,
                    child: VerticalDivider(
                      color: AppColors.hintTextColor,
                      thickness: 1.2,
                    ),
                  ),
                  SizedBox(width: width * 0.04),
                  AppText(
                    text: "Qty:",
                    style: appTextStyle(
                        14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: _getTotalQty(items),
                    style: appTextStyle(
                        14, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  const Spacer(),
                  AppText(
                    text: "₹${grandTotal.toStringAsFixed(0)}/-",
                    style: appTextStyle(
                        17, FontWeight.w800, AppColors.primaryTextColor),
                  ),
                ],
              ),

              SizedBox(height: height * 0.005),
              Divider(
                color: AppColors.hintTextColor.withOpacity(0.5),
                thickness: 1,
              ),
              SizedBox(height: height * 0.005),

              // Action Buttons
              if (quotation?.isConvertedToSale == true)
                // Converted: only Share button (full width)
                GestureDetector(
                  onTap: quotation != null ? () => _shareQuotation() : null,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: height * 0.015),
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.share_rounded,
                          color: AppColors.whiteColor,
                          size: 18,
                        ),
                        SizedBox(width: width * 0.02),
                        AppText(
                          text: "Share Quotation",
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.whiteColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
              Row(
                children: [
                  // Share Button
                  Expanded(
                    flex: 1,
                    child: GestureDetector(
                      onTap:
                          quotation != null ? () => _shareQuotation() : null,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: height * 0.015),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.share_rounded,
                              color: AppColors.primaryBlueColor,
                              size: 18,
                            ),
                            SizedBox(width: width * 0.015),
                            AppText(
                              text: "Share",
                              style: appTextStyle(
                                14,
                                FontWeight.w700,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (widget.isEditMode) ...[  
                  SizedBox(width: width * 0.02),

                  // Update Quotation Button
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: items.isNotEmpty
                          ? () => _updateQuotation(context)
                          : null,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: height * 0.015),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.orange,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.save_rounded,
                              color: Colors.orange,
                              size: 18,
                            ),
                            SizedBox(width: width * 0.015),
                            AppText(
                              text: "Update",
                              style: appTextStyle(
                                14,
                                FontWeight.w700,
                                Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ],

                  if (!widget.isEditMode) ...[  
                  SizedBox(width: width * 0.02),

                  // Convert to Sale Button
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: items.isNotEmpty
                          ? () => _convertToSale(context)
                          : null,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: height * 0.015),
                        decoration: BoxDecoration(
                          color: items.isNotEmpty
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey[400],
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: items.isNotEmpty
                              ? [
                                  BoxShadow(
                                    color: AppColors.primaryBlueColor
                                        .withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.point_of_sale_rounded,
                              color: AppColors.whiteColor,
                              size: 18,
                            ),
                            SizedBox(width: width * 0.015),
                            AppText(
                              text: "Convert to Sale",
                              style: appTextStyle(
                                14,
                                FontWeight.w700,
                                AppColors.whiteColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ],
                ],
              ),
              SizedBox(height: height * 0.008),
            ],
          ),
        );
      },
    );
  }

  String _getTotalQty(List<Items> items) {
    final total =
        items.fold<int>(0, (sum, item) => sum + (item.quantity ?? 0));
    return total.toString().padLeft(2, '0');
  }

  // ===== UPDATE QUOTATION =====
  Future<void> _updateQuotation(BuildContext context) async {
    final controller = context.read<QuatationController>();
    final quotation = controller.quotationDetail;
    if (quotation == null) return;

    if (quotation.isConvertedToSale == true) return;

    final items = quotation.items ?? [];
    if (items.isEmpty) return;

    final success = await controller.updateQuotation(context: context);

    if (success) {
      await controller.getAllQuotations(context: context);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  // ===== CONVERT TO SALE =====
  void _convertToSale(BuildContext context) {
    final controller = context.read<QuatationController>();
    final quotation = controller.quotationDetail;
    if (quotation == null) return;

    // Don't allow if already converted
    if (quotation.isConvertedToSale == true) return;

    final items = quotation.items ?? [];
    if (items.isEmpty) return;

    // Populate quotation cart from detail items
    controller.populateCartFromDetail();

    // Navigate to GenerateQuotationScreen in convert-to-sale mode
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GenerateQuotationScreen(
          isConvertToSale: true,
          branchId: quotation.branchId,
        ),
      ),
    );
  }

  // ========== SHARE METHODS ==========

  Future<pw.Document> _generatePdfDocument() async {
    final pdf = pw.Document();
    final quotation = context.read<QuatationController>().quotationDetail;

    if (quotation == null) {
      return pdf;
    }

    // Load Noto Sans font that supports the Rupee symbol (₹)
    final ttfRegular = await PdfGoogleFonts.notoSansRegular();
    final ttfBold = await PdfGoogleFonts.notoSansBold();

    final quotationNo = quotation.quotationNo ?? 'N/A';
    final branchName = quotation.branchName ?? 'N/A';
    final customerName = (quotation.customerName?.isEmpty ?? true)
        ? "Walk In Customer"
        : quotation.customerName!;
    final quotationDate = quotation.quotationDate != null
        ? DateFormat('dd MMM yyyy')
            .format(DateTime.parse(quotation.quotationDate!))
        : 'N/A';
    final createdBy = quotation.createdByUserName ?? 'N/A';
    final subTotal = quotation.subTotal ?? 0.0;
    final taxAmount = quotation.taxAmount ?? 0.0;
    final grandTotal = quotation.grandTotal ?? 0.0;
    final items = quotation.items ?? [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'QUOTATION',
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
                    'Quotation #: $quotationNo',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Branch: $branchName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Date: $quotationDate'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Customer: $customerName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Created By: $createdBy'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'QUOTATION ITEMS',
            style:
                pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey),
            columnWidths: {
              0: pw.FlexColumnWidth(0.8),
              1: pw.FlexColumnWidth(3),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1.5),
              4: pw.FlexColumnWidth(1.5),
              5: pw.FlexColumnWidth(1.8),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('#', isHeader: true),
                  _buildTableCell('Item', isHeader: true),
                  _buildTableCell('Qty', isHeader: true),
                  _buildTableCell('Rate', isHeader: true),
                  _buildTableCell('Tax %', isHeader: true),
                  _buildTableCell('Amount', isHeader: true),
                ],
              ),
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final baseName = item.itemName ?? 'Unknown Item';
                final itemName = (item.variantName != null &&
                        item.variantName!.isNotEmpty)
                    ? '$baseName (${item.variantName})'
                    : baseName;
                final quantity = item.quantity ?? 0;
                final rate = item.rate ?? 0.0;
                final tax = item.tax ?? 0.0;
                final amount = item.amount ?? 0.0;

                return pw.TableRow(
                  children: [
                    _buildTableCell('${index + 1}'),
                    _buildTableCell(itemName),
                    _buildTableCell('$quantity'),
                    _buildTableCell('₹${rate.toStringAsFixed(2)}'),
                    _buildTableCell('${tax.toStringAsFixed(1)}%'),
                    _buildTableCell('₹${amount.toStringAsFixed(2)}'),
                  ],
                );
              }).toList(),
            ],
          ),
          pw.SizedBox(height: 20),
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
                  _buildSummaryRowPdf(
                    'Tax Amount',
                    '₹${taxAmount.toStringAsFixed(2)}',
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
          fontWeight:
              isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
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

  Future<void> _shareQuotation() async {
    final quotation = context.read<QuatationController>().quotationDetail;
    if (quotation == null) return;

    // Pre-fill customer phone number if available
    if (quotation.customerMobile != null && quotation.customerMobile!.isNotEmpty) {
      _sharePhoneController.text = quotation.customerMobile!;
    } else {
      _sharePhoneController.clear();
    }

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: SizedBox(
            width: 500,
            child: _buildShareOptionsSheet(),
          ),
        ),
      );
    } else {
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
  }

  Widget _buildShareOptionsSheet() {
    final quotation = context.read<QuatationController>().quotationDetail;
    final customerName = quotation?.customerName?.trim();
    final isWalkIn = customerName == null || customerName.isEmpty;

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
                    text: 'Share Quotation',
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    text: isWalkIn
                        ? 'Share with Walk-in Customer'
                        : 'Share with ${customerName!.capitalizeFirst()}',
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
                              hintText: 'Enter customer phone number',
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
                      text: 'Share quotation as PDF attachment',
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

  String _generateQuotationMessage() {
    final quotation = context.read<QuatationController>().quotationDetail;
    if (quotation == null) return '';

    final quotationNo = quotation.quotationNo ?? 'N/A';
    final quotationDate = quotation.quotationDate != null
        ? DateFormat('dd MMM yyyy')
            .format(DateTime.parse(quotation.quotationDate!))
        : 'N/A';
    final customerName = (quotation.customerName?.isEmpty ?? true)
        ? 'Walk In Customer'
        : quotation.customerName!;
    final subTotal = quotation.subTotal ?? 0.0;
    final taxAmount = quotation.taxAmount ?? 0.0;
    final grandTotal = quotation.grandTotal ?? 0.0;
    final items = quotation.items ?? [];

    final buffer = StringBuffer();
    buffer.writeln('QUOTATION');
    buffer.writeln('Quotation #$quotationNo');
    buffer.writeln('Date: $quotationDate');
    buffer.writeln('Customer: $customerName');
    buffer.writeln('');
    buffer.writeln('Items:');

    for (final item in items) {
      final baseName = item.itemName ?? 'Item';
      final name =
          (item.variantName != null && item.variantName!.isNotEmpty)
              ? '$baseName (${item.variantName})'
              : baseName;
      final qty = item.quantity ?? 0;
      final amount = item.amount ?? 0.0;
      buffer.writeln('$name x$qty - Rs.${amount.toStringAsFixed(2)}');
    }

    buffer.writeln('');
    buffer.writeln('Sub Total: Rs.${subTotal.toStringAsFixed(2)}');
    if (taxAmount > 0) {
      buffer.writeln('Tax: Rs.${taxAmount.toStringAsFixed(2)}');
    }
    buffer.writeln('Grand Total: Rs.${grandTotal.toStringAsFixed(2)}');
    buffer.writeln('');
    buffer.writeln('Thank you!');

    return buffer.toString();
  }

  Future<File> _generatePdfFile() async {
    final pdf = await _generatePdfDocument();
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final quotation = context.read<QuatationController>().quotationDetail;
    final quotationNo = quotation?.quotationNo ?? 'N/A';
    final file = File('${dir.path}/quotation_$quotationNo.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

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

    final message = _generateQuotationMessage();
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
    final quotation = context.read<QuatationController>().quotationDetail;
    await Share.share(
      message,
      subject: 'Quotation #${quotation?.quotationNo ?? ""}',
    );
  }

  Future<void> _shareViaSMS(String phoneNumber) async {
    final message = _generateQuotationMessage();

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
        await Share.share(message, subject: 'Quotation');
      }
    } catch (e) {
      await Share.share(message, subject: 'Quotation');
    }
  }

  Future<void> _shareViaEmail() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final quotation =
          context.read<QuatationController>().quotationDetail;
      final quotationNo = quotation?.quotationNo ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Quotation #$quotationNo',
        text: 'Please find the quotation document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Could not share quotation');
    }
  }

  Future<void> _shareAsPdf() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final quotation =
          context.read<QuatationController>().quotationDetail;
      final quotationNo = quotation?.quotationNo ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Quotation #$quotationNo',
        text: 'Please find the quotation document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Error sharing quotation: $e');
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
}
