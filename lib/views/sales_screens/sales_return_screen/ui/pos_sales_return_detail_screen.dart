import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/get_all_pos_sales_return_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class PosSalesReturnDetailScreen extends StatefulWidget {
  final int returnId;

  const PosSalesReturnDetailScreen({
    super.key,
    required this.returnId,
  });

  @override
  State<PosSalesReturnDetailScreen> createState() =>
      _PosSalesReturnDetailScreenState();
}

class _PosSalesReturnDetailScreenState
    extends State<PosSalesReturnDetailScreen> {
  final TextEditingController _sharePhoneController = TextEditingController();
  final ThermalPrintService _thermalPrintService = ThermalPrintService();
  bool _showReceiptPreview = true;

  @override
  void dispose() {
    _sharePhoneController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();
    _fetchGeneralSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LoaderOverlay.show(context);
      context.read<SalesReturnController>().fetchSalesReturnDetail(
            context: context,
            id: widget.returnId,
          );
    });
  }

  Future<void> _fetchGeneralSettings() async {
    try {
      final controller = Provider.of<GeneralSettingsController>(
        context,
        listen: false,
      );

      if (controller.getGeneralSettings.isEmpty) {
        await controller.fetchGeneralSettings(context: context);
      }

      if (mounted && controller.getGeneralSettings.isNotEmpty) {
        final settings = controller.getGeneralSettings.first;
        setState(() {
          _showReceiptPreview = settings.receiptPreview ?? true;
        });
      }
    } catch (e) {
      // Silent fail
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
        title: 'Sales Return Details',
        showBackButton: true,
        centerTitle: true,
      ),
      body: Consumer<SalesReturnController>(
        builder: (context, provider, child) {
          // Hide loader when loading completes
          if (!provider.isDetailLoading) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              LoaderOverlay.hide();
            });
          }

          final salesReturn = provider.salesReturnDetail;

          if (salesReturn == null && !provider.isDetailLoading) {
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

          // Guard clause: don't render if still null
          if (salesReturn == null) {
            return SizedBox.shrink();
          }

          if (isTablet && isLandscape) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column: Return Info + Customer
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      spacing: 16,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildReturnInfoCard(height, width, salesReturn),
                        _buildCustomerCard(height, width, salesReturn),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                // Right column: Items + Total + Actions
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      spacing: 16,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildItemsSection(height, width, salesReturn),
                        _buildTotalSummary(height, width, salesReturn),
                        const SizedBox(height: 16),
                        _buildActionButtons(context, width, height),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 24 : width * 0.05,
              vertical: isTablet ? 20 : height * 0.02,
            ),
            child: Column(
              spacing: isTablet ? 16 : height * 0.02,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Return Info Card
                _buildReturnInfoCard(
                  height,
                  width,
                  salesReturn,
                ),

                // Customer Details Card
                _buildCustomerCard(
                  height,
                  width,
                  salesReturn,
                ),

                // Items List
                _buildItemsSection(
                  height,
                  width,
                  salesReturn,
                ),

                // Total Summary
                _buildTotalSummary(
                  height,
                  width,
                  salesReturn,
                ),

                SizedBox(height: isTablet ? 20 : height * 0.03),

                // Action Buttons
                _buildActionButtons(context, width, height),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReturnInfoCard(
    double height,
    double width,
    GetAllPosSalesReturn salesReturn,
  ) {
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
        spacing: height * 0.015,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: "Return Information",
            style: appTextStyle(
              16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          Divider(color: AppColors.lightGrey),
          _buildInfoRow("Return Number", salesReturn.returnNumber ?? "N/A"),
          _buildInfoRow("Bill Number", salesReturn.billNo ?? "N/A"),
          if (salesReturn.branchName != null && salesReturn.branchName!.isNotEmpty)
            _buildInfoRow("Branch", salesReturn.branchName!),
          _buildInfoRow(
            "Return Date",
            salesReturn.returnDate != null
                ? DateFormat('dd MMM yyyy').format(salesReturn.returnDate!)
                : "N/A",
          ),
          _buildInfoRow(
            "Refund Method",
            _getRefundMethodName(salesReturn.refundMethod),
          ),
          if (salesReturn.createdByUserName != null && salesReturn.createdByUserName!.isNotEmpty)
            _buildInfoRow(
              "Created By",
              salesReturn.createdByUserName!.capitalizeFirst(),
            ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(
    double height,
    double width,
    GetAllPosSalesReturn salesReturn,
  ) {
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
        spacing: height * 0.015,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: "Customer Details",
            style: appTextStyle(
              16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          Divider(color: AppColors.lightGrey),
          _buildInfoRow(
            "Name",
            (salesReturn.customerName?.isEmpty ?? true)
                ? "Walk In Customer"
                : salesReturn.customerName!.capitalizeFirst(),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSection(
    double height,
    double width,
    GetAllPosSalesReturn salesReturn,
  ) {
    final items = salesReturn.items ?? [];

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
        spacing: height * 0.015,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: "Returned Items",
            style: appTextStyle(
              16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          Divider(color: AppColors.lightGrey),
          if (items.isEmpty)
            AppText(
              text: "No items found",
              style: appTextStyle(
                14,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
            )
          else
            ...items.map((item) => _buildItemCard(height, width, item)),
        ],
      ),
    );
  }

  Widget _buildItemCard(
    double height,
    double width,
    SalesReturnItem item,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: height * 0.015),
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: AppColors.lightGrey.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightGrey, width: 1),
      ),
      child: Column(
        spacing: height * 0.01,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: item.itemName?.capitalizeFirst() ?? "N/A",
                      style: appTextStyle(
                        15,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.variantName != null && item.variantName!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: AppText(
                          text: 'Variant: ${item.variantName!.capitalizeFirst()}',
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              AppText(
                text: "₹${(item.amount ?? 0).toStringAsFixed(2)}",
                style: appTextStyle(
                  15,
                  FontWeight.w700,
                  AppColors.primaryBlueColor,
                ),
              ),
            ],
          ),
          CustomPaint(
            size: Size(width, 1),
            painter: DashedLinePainter(
              color: AppColors.lightGrey,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: height * 0.005,
                children: [
                  AppText(
                    text: "Quantity",
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  AppText(
                    text: "${item.quantity ?? 0}",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: height * 0.005,
                children: [
                  AppText(
                    text: "Rate",
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  AppText(
                    text: "₹${(item.rate ?? 0).toStringAsFixed(2)}",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: height * 0.005,
                children: [
                  AppText(
                    text: "Tax",
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  AppText(
                    text: "₹${(item.tax ?? 0).toStringAsFixed(2)}",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (item.reason != null && item.reason!.isNotEmpty) ...[
            SizedBox(height: height * 0.005),
            AppText(
              text: "Reason: ${item.reason}",
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTotalSummary(
    double height,
    double width,
    GetAllPosSalesReturn salesReturn,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryBlueColor, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            text: "Total Refund Amount",
            style: appTextStyle(
              16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          AppText(
            text: "₹${(salesReturn.totalAmount ?? 0).toStringAsFixed(2)}",
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.green,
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
          style: appTextStyle(
            14,
            FontWeight.w600,
            AppColors.mediumGrey,
          ),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            14,
            FontWeight.w600,
            AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  String _getRefundMethodName(int? refundMethod) {
    switch (refundMethod) {
      case 1:
        return 'Cash Refund';
      case 2:
        return 'Bank Transfer';
      case 3:
        return 'Credit Note';
      case 4:
        return 'UPI Refund';
      default:
        return 'N/A';
    }
  }

  Widget _buildActionButtons(
    BuildContext context,
    double width,
    double height,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _printSalesReturn(),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.018,
                  ),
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.print,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: width * 0.02),
                        AppText(
                          text: "Print",
                          style: appTextStyle(
                            15,
                            FontWeight.w700,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: width * 0.03),
            Expanded(
              child: GestureDetector(
                onTap: () => _shareSalesReturn(),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.018,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.green, width: 2),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.share,
                          color: Colors.green,
                          size: 20,
                        ),
                        SizedBox(width: width * 0.02),
                        AppText(
                          text: "Share",
                          style: appTextStyle(
                            15,
                            FontWeight.w700,
                            Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<pw.Document> _generatePdfDocument() async {
    final pdf = pw.Document();
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;

    if (salesReturn == null) {
      return pdf;
    }

    final returnNumber = salesReturn.returnNumber ?? 'N/A';
    final billNo = salesReturn.billNo ?? 'N/A';
    final branchName = salesReturn.branchName ?? 'N/A';
    final customerName = (salesReturn.customerName?.isEmpty ?? true)
        ? "Walk In Customer"
        : salesReturn.customerName!;
    final returnDate = salesReturn.returnDate != null
        ? DateFormat('dd MMM yyyy').format(salesReturn.returnDate!)
        : 'N/A';
    final refundMethod = _getRefundMethodName(salesReturn.refundMethod);
    final createdBy = salesReturn.createdByUserName ?? 'N/A';
    final totalAmount = salesReturn.totalAmount ?? 0.0;
    final items = salesReturn.items ?? [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'SALES RETURN',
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

          // Return Details
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Return #: $returnNumber',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Original Bill: $billNo'),
                  pw.SizedBox(height: 4),
                  pw.Text('Branch: $branchName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Date: $returnDate'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Customer: $customerName'),
                  pw.SizedBox(height: 4),
                  pw.Text('Refund: $refundMethod'),
                  pw.SizedBox(height: 4),
                  pw.Text('Created By: $createdBy'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Items Table
          pw.Text(
            'RETURNED ITEMS',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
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
              // Header Row
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('#', isHeader: true),
                  _buildTableCell('Item', isHeader: true),
                  _buildTableCell('Qty', isHeader: true),
                  _buildTableCell('Rate', isHeader: true),
                  _buildTableCell('Tax', isHeader: true),
                  _buildTableCell('Amount', isHeader: true),
                ],
              ),
              // Data Rows
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final itemName = item.displayName.isNotEmpty ? item.displayName : 'Unknown Item';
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
                    _buildTableCell('₹${tax.toStringAsFixed(2)}'),
                    _buildTableCell('₹${amount.toStringAsFixed(2)}'),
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
                    'Total Refund Amount',
                    '₹${totalAmount.toStringAsFixed(2)}',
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

  Future<void> _printSalesReturn() async {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return;

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: SizedBox(
            width: 420,
            child: _buildPrintOptionsSheet(),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => _buildPrintOptionsSheet(),
      );
    }
  }

  Widget _buildPrintOptionsSheet() {
    return Container(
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
            text: 'Print Options',
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 16),
          // Thermal Preview Option
          if (_showReceiptPreview) ...[
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.visibility_outlined,
                  color: Colors.orange,
                ),
              ),
              title: AppText(
                text: 'Preview Thermal Receipt',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              subtitle: AppText(
                text: 'View the actual print layout',
                style: appTextStyle(
                  12,
                  FontWeight.w400,
                  AppColors.mediumGrey,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                _previewThermalReceipt();
              },
            ),
            const Divider(),
          ],
          // Thermal Receipt Option
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.receipt_long,
                color: AppColors.primaryBlueColor,
              ),
            ),
            title: AppText(
              text: 'Thermal Receipt',
              style: appTextStyle(
                16,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            subtitle: AppText(
              text: 'Print using Bluetooth thermal printer',
              style: appTextStyle(
                12,
                FontWeight.w400,
                AppColors.mediumGrey,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              _printThermalReceipt();
            },
          ),
          const Divider(),
          // PDF Print Option
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.picture_as_pdf, color: Colors.green),
            ),
            title: AppText(
              text: 'PDF Document',
              style: appTextStyle(
                16,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            subtitle: AppText(
              text: 'Print A4 size PDF document',
              style: appTextStyle(
                12,
                FontWeight.w400,
                AppColors.mediumGrey,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              _printPdfSalesReturn();
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _printPdfSalesReturn() async {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return;

    try {
      final pdf = await _generatePdfDocument();
      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      _showErrorSnackBar('Error generating PDF: $e');
    }
  }

  Future<void> _shareSalesReturn() async {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return;

    _sharePhoneController.clear();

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
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    final customerName = salesReturn?.customerName?.trim();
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
                    text: 'Share Sales Return',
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

                  // Phone number input
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.withOpacity(0.3)),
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

                  // Share Options
                  Row(
                    children: [
                      // WhatsApp
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.chat,
                          label: 'WhatsApp',
                          color: const Color(0xFF25D366),
                          onTap: () {
                            final phone = _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaWhatsApp(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // SMS
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.sms_outlined,
                          label: 'SMS',
                          color: Colors.blue,
                          onTap: () {
                            final phone = _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaSMS(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Email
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

                  // Share PDF with attachment
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.green,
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
                      text: 'Share sales return as PDF attachment',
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

  String _generateSalesReturnMessage() {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return '';

    final returnNumber = salesReturn.returnNumber ?? 'N/A';
    final billNo = salesReturn.billNo ?? 'N/A';
    final returnDate = salesReturn.returnDate != null
        ? DateFormat('dd MMM yyyy').format(salesReturn.returnDate!)
        : 'N/A';
    final customerName = (salesReturn.customerName?.isEmpty ?? true)
        ? 'Walk In Customer'
        : salesReturn.customerName!;
    final refundMethod = _getRefundMethodName(salesReturn.refundMethod);
    final totalAmount = salesReturn.totalAmount ?? 0.0;
    final items = salesReturn.items ?? [];

    final buffer = StringBuffer();
    buffer.writeln('SALES RETURN');
    buffer.writeln('Return #$returnNumber');
    buffer.writeln('Original Bill: $billNo');
    buffer.writeln('Date: $returnDate');
    buffer.writeln('Customer: $customerName');
    buffer.writeln('Refund: $refundMethod');
    buffer.writeln('');
    buffer.writeln('Returned Items:');

    for (final item in items) {
      final name = item.displayName.isNotEmpty ? item.displayName : 'Item';
      final qty = item.quantity ?? 0;
      final amount = item.amount ?? 0.0;
      buffer.writeln('$name x${qty.toStringAsFixed(qty % 1 == 0 ? 0 : 2)} - Rs.${amount.toStringAsFixed(2)}');
    }

    buffer.writeln('');
    buffer.writeln('Total Refund: Rs.${totalAmount.toStringAsFixed(2)}');
    buffer.writeln('');
    buffer.writeln('Thank you!');

    return buffer.toString();
  }

  Future<File> _generatePdfFile() async {
    final pdf = await _generatePdfDocument();
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    final returnNumber = salesReturn?.returnNumber ?? 'N/A';
    final file = File('${dir.path}/sales_return_$returnNumber.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _shareViaWhatsApp(String phoneNumber) async {
    if (phoneNumber.isEmpty) {
      _showErrorSnackBar('Please enter a phone number');
      return;
    }

    String formattedPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.length == 10) {
      formattedPhone = '91$formattedPhone';
    }

    final message = _generateSalesReturnMessage();
    final encodedMessage = Uri.encodeComponent(message);

    // Try different WhatsApp URL formats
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

    // If all WhatsApp methods fail, fallback to general share
    _showErrorSnackBar('WhatsApp not available. Using general share...');
    await Future.delayed(const Duration(milliseconds: 500));
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    await Share.share(
      message,
      subject: 'Sales Return #${salesReturn?.returnNumber ?? ""}',
    );
  }

  Future<void> _shareViaSMS(String phoneNumber) async {
    final message = _generateSalesReturnMessage();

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
          // Use smsto: scheme on Android for better compatibility
          smsUri = Uri.parse(
            'smsto:$phoneNumber?body=${Uri.encodeComponent(message)}',
          );
        }
      } else {
        smsUri = Uri.parse('smsto:?body=${Uri.encodeComponent(message)}');
      }

      final launched = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        await Share.share(message, subject: 'Sales Return');
      }
    } catch (e) {
      await Share.share(message, subject: 'Sales Return');
    }
  }

  Future<void> _shareViaEmail() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
      final returnNumber = salesReturn?.returnNumber ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Sales Return #$returnNumber',
        text: 'Please find the sales return document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Could not share sales return');
    }
  }

  Future<void> _shareAsPdf() async {
    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
      final returnNumber = salesReturn?.returnNumber ?? 'N/A';

      if (mounted) Navigator.of(context).pop();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Sales Return #$returnNumber',
        text: 'Please find the sales return document attached.',
        sharePositionOrigin: _getShareOrigin(),
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Error sharing sales return: $e');
    }
  }

  Rect _getShareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return Rect.zero;
  }

  Future<void> _printThermalReceipt() async {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return;

    if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
      _showPrinterNotConnectedDialog();
      return;
    }

    final template = await _getCustomizedTemplate();
    final receiptData = _convertToReceiptData(salesReturn);

    _showLoadingDialog('Printing receipt...');

    try {
      final result = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      if (mounted) Navigator.of(context).pop();

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 10),
                Text(result.message ?? 'Receipt printed successfully'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showErrorSnackBar(result.message ?? 'Print failed');
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Print error: $e');
    }
  }

  Future<void> _previewThermalReceipt() async {
    final salesReturn = context.read<SalesReturnController>().salesReturnDetail;
    if (salesReturn == null) return;

    _showLoadingDialog('Loading preview...');

    try {
      final template = await _getCustomizedTemplate();
      final receiptData = _convertToReceiptData(salesReturn);
      final preview = _thermalPrintService.generatePreview(
        receiptData: receiptData,
        template: template,
      );

      if (mounted) Navigator.of(context).pop();

      _showThermalPreviewDialog(preview);
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Preview error: $e');
    }
  }

  Future<ReceiptTemplateModel> _getCustomizedTemplate() async {
    final controller = context.read<ReceiptTemplateController>();
    final settings = await controller.fetchSelectedTemplateSettings(
      context: context,
      showLoader: false,
    );

    final templateId = settings?.templateId;

    ReceiptTemplateModel template;
    switch (templateId) {
      case 'compact_58mm':
        template = ReceiptTemplates.compact58mm;
        break;
      case 'standard_58mm':
        template = ReceiptTemplates.standard58mm;
        break;
      case 'standard_80mm':
        template = ReceiptTemplates.standard80mm;
        break;
      case 'detailed_80mm':
        template = ReceiptTemplates.detailed80mm;
        break;
      case 'retail_80mm_qr':
        template = ReceiptTemplates.retail80mmWithQR;
        break;
      default:
        template = ReceiptTemplates.standard80mm;
    }

    if (settings?.defaultSettings == null) {
      return template;
    }

    final apiSettings = settings!.defaultSettings!;
    final footer = apiSettings.footer;
    final itemColumns = apiSettings.itemColumns;
    final updatedItemConfig = template.itemConfig.copyWith(
      showHsn: itemColumns?.showHsn ?? template.itemConfig.showHsn,
      showMrp: itemColumns?.showMrp ?? template.itemConfig.showMrp,
      showRate: itemColumns?.showRate ?? template.itemConfig.showRate,
    );

    return template.copyWith(
      showLogo: apiSettings.showLogo ?? template.showLogo,
      showQrCode: apiSettings.showQrCode ?? template.showQrCode,
      showBarcode: apiSettings.showBarcode ?? template.showBarcode,
      showMrp: apiSettings.showMrp ?? template.showMrp,
      showSavings: apiSettings.showSavings ?? template.showSavings,
      showTaxBreakdown: apiSettings.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords: apiSettings.showAmountInWords ?? template.showAmountInWords,
      showCashReceived: apiSettings.showCashReceived ?? template.showCashReceived,
      showBalanceGiven: apiSettings.showBalanceGiven ?? template.showBalanceGiven,
      itemConfig: updatedItemConfig,
      footer: template.footer.copyWith(
        showThankYouMessage:
            footer?.showThankYouMessage ?? template.footer.showThankYouMessage,
        thankYouMessage:
            footer?.thankYouMessage ?? template.footer.thankYouMessage,
        showReturnPolicy: false,
        customMessage: footer?.customMessage,
      ),
    );
  }

  ReceiptData _convertToReceiptData(GetAllPosSalesReturn salesReturn) {
    final items = salesReturn.items ?? [];
    final returnNumber = salesReturn.returnNumber ?? 'N/A';
    final customerName = salesReturn.customerName?.trim();
    final totalAmount = salesReturn.totalAmount ?? 0.0;
    final refundMethod = _getRefundMethodName(salesReturn.refundMethod);
    final store = salesReturn.storeDetails;

    final subtotal = salesReturn.subtotal ?? 0.0;
    final totalTax = salesReturn.tax ?? 0.0;

    final receiptItems = items.map((item) {
      final name = item.displayName.isNotEmpty ? item.displayName : 'Item';
      final qty = item.quantity ?? 0.0;
      final rate = item.rate ?? 0.0;

      return ReceiptItemData(
        name: name,
        hsnCode: item.hsnCode,
        quantity: qty,
        mrp: item.mrp ?? rate,
        rate: rate,
        amount: item.amount ?? 0.0,
        taxPercent: item.taxPercent ?? 0.0,
        taxAmount: item.tax ?? 0.0,
        discountPercent: item.discountPercent ?? 0.0,
        savings: item.savings ?? 0.0,
      );
    }).toList();

    DateTime returnDate;
    try {
      returnDate = salesReturn.returnDate ?? DateTime.now();
    } catch (e) {
      returnDate = DateTime.now();
    }

    // Build logo URL if store has logo
    String? logoPath;
    if (store?.logo != null && store!.logo!.isNotEmpty) {
      final storeLogo = store.logo!;
      logoPath = storeLogo.startsWith('http') || storeLogo.startsWith('/')
          ? storeLogo
          : '${ApiEndpoint.baseUrl}$storeLogo';
    }

    return ReceiptData(
      storeName: store?.storeName,
      storeAddress: store?.address != null
          ? '${store!.address}${store.city != null ? ', ${store.city}' : ''}'
          : null,
      storePhone: store?.phone,
      storeEmail: store?.email,
      gstNumber: store?.gstin,
      logoPath: logoPath,
      invoiceNumber: 'RET: $returnNumber',
      invoiceDate: returnDate,
      customerName: (customerName?.isEmpty ?? true) ? 'Walk In Customer' : customerName,
      customerPhone: salesReturn.customerPhone,
      branchName: salesReturn.branchName,
      items: receiptItems,
      subtotal: subtotal,
      taxAmount: totalTax,
      total: totalAmount,
      discountAmount: salesReturn.discount ?? 0.0,
      taxType: salesReturn.taxType,
      cgstAmount: salesReturn.cgstAmount ?? 0.0,
      sgstAmount: salesReturn.sgstAmount ?? 0.0,
      igstAmount: salesReturn.igstAmount ?? 0.0,
      paymentMethod: refundMethod,
      barcodeData: salesReturn.barcodeData,
      customMessage: 'Sales Return - Thank you!',
    );
  }

  void _showThermalPreviewDialog(ThermalReceiptPreview preview) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.85,
            maxWidth: screenWidth * 0.95,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText(
                      text: 'Thermal Receipt Preview',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close, size: 24),
                    ),
                  ],
                ),
              ),

              // Receipt Area
              Flexible(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Logo
                          if (preview.showLogo && preview.logoPath != null) ...[
                            _buildLogoPreview(preview.logoPath!),
                            const SizedBox(height: 12),
                          ],

                          // Receipt Body
                          SizedBox(
                            width: preview.paperSize == ReceiptPaperSize.mm80
                                ? 330.0
                                : 220.0,
                            child: Text(
                              preview.bodyText,
                              textAlign: TextAlign.left,
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                fontSize: 11,
                                height: 1.35,
                                color: Colors.black87,
                              ),
                            ),
                          ),

                          // Grand Total
                          if (preview.grandTotalText.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                preview.grandTotalText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  height: 1.35,
                                  color: Colors.black,
                                ),
                              ),
                            ),

                          // Barcode
                          if (preview.showBarcode && preview.barcodeData != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: SizedBox(
                                width: preview.paperSize == ReceiptPaperSize.mm80
                                    ? 300.0
                                    : 190.0,
                                child: BarcodeWidget(
                                  barcode: Barcode.code128(),
                                  data: preview.barcodeData!,
                                  height: 55,
                                  drawText: false,
                                ),
                              ),
                            ),

                          // QR Code
                          if (preview.showQrCode && preview.qrCodeData != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    QrImageView(
                                      data: preview.qrCodeData!,
                                      size: 110,
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Scan for UPI Payment',
                                      style: TextStyle(
                                        fontFamily: 'Courier',
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Footer
                          if (preview.footerText.isNotEmpty)
                            SizedBox(
                              width: preview.paperSize == ReceiptPaperSize.mm80
                                  ? 330.0
                                  : 220.0,
                              child: Text(
                                preview.footerText,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  height: 1.35,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Close Button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: AppText(
                      text: 'Close',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.whiteColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoPreview(String logoPath) {
    if (logoPath.startsWith('http://') || logoPath.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: logoPath,
        height: 60,
        fit: BoxFit.contain,
        errorWidget: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    if (logoPath.startsWith('assets/')) {
      return Image.asset(logoPath, height: 60, fit: BoxFit.contain);
    }

    final file = File(logoPath);
    if (file.existsSync()) {
      return Image.file(file, height: 60, fit: BoxFit.contain);
    }

    return const SizedBox.shrink();
  }

  void _showPrinterNotConnectedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.print_disabled, color: Colors.orange),
            const SizedBox(width: 10),
            AppText(
              text: 'No Printer Connected',
              style: appTextStyle(
                18,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: 'Please connect a thermal printer first.',
              style: appTextStyle(
                14,
                FontWeight.w400,
                AppColors.primaryTextColor,
              ),
            ),
            const SizedBox(height: 16),
            AppText(
              text:
                  'Go to Settings → Printer Configuration to set up your printer.',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              text: 'Cancel',
              style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrinterConfigurationScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: AppText(
              text: 'Go to Settings',
              style: appTextStyle(14, FontWeight.w600, AppColors.whiteColor),
            ),
          ),
        ],
      ),
    );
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
