import 'dart:io';
import 'package:accounting_flutter/model/request_model/purchase_return_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/controller/purchase_return_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AddPurchaseReturnDialog extends StatefulWidget {
  const AddPurchaseReturnDialog({super.key});

  @override
  State<AddPurchaseReturnDialog> createState() => _AddPurchaseReturnDialogState();
}

class PurchaseReturnItem {
  int? purchaseItemId;
  int? itemId;
  String? itemName;
  String? itemCode;
  String? imageUrl;
  String? variantName;
  double quantity;
  double maxQuantity;
  double rate;
  double taxPercent;
  double discountPercent;
  double discountAmount;
  String? reason;
  bool? purchaseTaxInclusive;
  List<String>? serialNumbers;
  List<String> selectedSerialNumbers;

  PurchaseReturnItem({
    this.purchaseItemId,
    this.itemId,
    this.itemName,
    this.itemCode,
    this.imageUrl,
    this.variantName,
    this.quantity = 1,
    this.maxQuantity = 0,
    this.rate = 0.0,
    this.taxPercent = 0.0,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    this.reason,
    this.purchaseTaxInclusive,
    this.serialNumbers,
    List<String>? selectedSerialNumbers,
  }) : selectedSerialNumbers = selectedSerialNumbers ?? [];
}

class _AddPurchaseReturnDialogState extends State<AddPurchaseReturnDialog> {
  final TextEditingController _invoiceNumberController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  List<PurchaseReturnItem> returnItems = [];
  double totalRefundAmount = 0.0;
  double totalSubTotal = 0.0;
  double totalTaxAmount = 0.0;
  Map<int, TextEditingController> quantityControllers = {};
  int? _expandedSerialIndex;
  
  // Invoice details
  String? vendorName;
  int? vendorId;
  int? purchaseId;
  int? branchId;
  String? invoiceNumber;
  String? invoiceDate;
  String? branchName;
  double? subtotal;
  double? taxAmount;
  double? grandTotal;
  String? gstType;
  String? paymentType;

  @override
  void dispose() {
    _invoiceNumberController.dispose();
    _reasonController.dispose();
    _remarksController.dispose();
    quantityControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  /// Adjust serial number selection when quantity changes
  void _adjustSerialSelection(PurchaseReturnItem item) {
    if (item.serialNumbers == null || item.serialNumbers!.isEmpty) return;
    final requiredCount = item.quantity.toInt();
    if (requiredCount >= item.maxQuantity.toInt()) {
      // Returning all - auto-select all
      item.selectedSerialNumbers = List<String>.from(item.serialNumbers!);
    } else if (item.selectedSerialNumbers.length > requiredCount) {
      // Trim excess selections
      item.selectedSerialNumbers = item.selectedSerialNumbers.sublist(0, requiredCount);
    }
  }

  void _calculateTotal() {
    setState(() {
      totalSubTotal = 0.0;
      totalTaxAmount = 0.0;
      for (var item in returnItems) {
        // For inclusive items, extract base cost (without tax)
        // Round to 2dp to match API's intermediate rounding
        double costPerUnit;
        if (item.purchaseTaxInclusive == true && item.taxPercent > 0) {
          costPerUnit = double.parse((item.rate / (1 + item.taxPercent / 100)).toStringAsFixed(2));
        } else {
          costPerUnit = item.rate;
        }

        final grossAmount = double.parse((costPerUnit * item.quantity).toStringAsFixed(2));
        // Calculate discount amount for current quantity
        final discountPerUnit = item.maxQuantity > 0
            ? item.discountAmount / item.maxQuantity
            : 0.0;
        final discount = double.parse((discountPerUnit * item.quantity).toStringAsFixed(2));
        final taxableAmount = double.parse((grossAmount - discount).toStringAsFixed(2));
        final tax = double.parse((taxableAmount * (item.taxPercent / 100)).toStringAsFixed(2));
        totalSubTotal += taxableAmount;
        totalTaxAmount += tax;
      }
      totalRefundAmount = double.parse((totalSubTotal + totalTaxAmount).toStringAsFixed(2));
    });
  }

  void _removeReturnItem(int index) {
    setState(() {
      quantityControllers[index]?.dispose();
      quantityControllers.remove(index);
      returnItems.removeAt(index);
      _calculateTotal();
    });
  }

  Future<void> _submitPurchaseReturn() async {
    // Validate invoice is loaded
    if (purchaseId == null || returnItems.isEmpty) {
      NotifySnackBar.show(
        "Please load an invoice first",
        SnackBarType.Fail,
      );
      return;
    }

    // Validate at least one item has quantity > 0
    final hasValidQuantity = returnItems.any((item) => item.quantity > 0);
    if (!hasValidQuantity) {
      NotifySnackBar.show(
        "Please add at least one item with quantity greater than 0",
        SnackBarType.Fail,
      );
      return;
    }

    // Filter out items with quantity 0
    final validItems = returnItems.where((item) => item.quantity > 0).toList();
    if (validItems.isEmpty) {
      NotifySnackBar.show(
        "No items with valid quantity to return",
        SnackBarType.Fail,
      );
      return;
    }

    // Validate serial number selection
    for (var item in validItems) {
      if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
        if (item.selectedSerialNumbers.length != item.quantity.toInt()) {
          NotifySnackBar.show(
            "Please select ${item.quantity.toInt()} serial number${item.quantity.toInt() > 1 ? 's' : ''} for ${item.itemName}",
            SnackBarType.Fail,
          );
          return;
        }
      }
    }

    // Prepare items for API
    final items = validItems.map((item) {
      return PurchaseReturnItemRequest(
        purchaseItemId: item.purchaseItemId,
        itemId: item.itemId,
        quantity: item.quantity,
        reason: item.reason,
        serialNumbers: item.serialNumbers != null && item.serialNumbers!.isNotEmpty
            ? item.selectedSerialNumbers
            : null,
      );
    }).toList();

    // Create request model
    final purchaseReturnData = PurchaseReturnRequestModel(
      branchId: branchId,
      purchaseId: purchaseId,
      returnDate: DateTime.now().toIso8601String(),
      vendorId: vendorId,
      subTotal: totalSubTotal,
      taxAmount: totalTaxAmount,
      grandTotal: totalRefundAmount,
      reason: _reasonController.text.trim().isNotEmpty ? _reasonController.text.trim() : null,
      remarks: _remarksController.text.trim().isNotEmpty ? _remarksController.text.trim() : null,
      purchaseReturnItems: items,
    );

    // Call API
    final controller = Provider.of<PurchaseReturnController>(context, listen: false);
    final success = await controller.createPurchaseReturn(
      context: context,
      purchaseReturnData: purchaseReturnData,
    );

    if (success) {
      // Clear form after successful submission
      setState(() {
        _invoiceNumberController.clear();
        _reasonController.clear();
        _remarksController.clear();
        vendorId = null;
        purchaseId = null;
        branchId = null;
        vendorName = null;
        invoiceNumber = null;
        invoiceDate = null;
        branchName = null;
        subtotal = null;
        taxAmount = null;
        grandTotal = null;
        gstType = null;
        paymentType = null;
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();
        totalRefundAmount = 0.0;
        totalSubTotal = 0.0;
        totalTaxAmount = 0.0;
      });

      // Navigate back
      Navigator.pop(context);
    }
  }

  Future<void> _fetchInvoiceItems(String invoiceNo) async {
    final controller = Provider.of<PurchaseReturnController>(context, listen: false);
    final invoice = await controller.fetchPurchaseInfoByInvoiceNo(
      context: context,
      invoiceNo: invoiceNo,
      showLoader: true,
    );

    if (invoice != null && invoice.purchaseItems != null) {
      setState(() {
        // Store invoice details
        purchaseId = invoice.purchaseId;
        branchId = invoice.branchId;
        vendorId = invoice.vendorId;
        vendorName = invoice.vendorName;
        invoiceNumber = invoice.invoiceNumber;
        invoiceDate = invoice.invoiceDate?.toIso8601String();
        branchName = invoice.branchName;
        subtotal = (invoice.subTotal ?? 0).toDouble();
        taxAmount = (invoice.taxAmount ?? 0).toDouble();
        grandTotal = (invoice.grandTotal ?? 0).toDouble();
        gstType = invoice.gstType;
        paymentType = invoice.paymentType;
        
        // Clear existing items
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();

        // Add invoice items to return items
        for (int i = 0; i < invoice.purchaseItems!.length; i++) {
          final purchaseItem = invoice.purchaseItems![i];
          // Calculate available quantity
          final availableQty = (purchaseItem.availableQuantity ?? 0).toDouble();
          
          // Only add items with available quantity > 0
          if (availableQty > 0) {
            final returnItem = PurchaseReturnItem(
              purchaseItemId: purchaseItem.purchaseItemId,
              itemId: purchaseItem.itemId,
              itemName: purchaseItem.itemName,
              itemCode: purchaseItem.itemCode,
              imageUrl: purchaseItem.imageUrl,
              variantName: purchaseItem.variantName,
              quantity: availableQty,
              maxQuantity: availableQty,
              rate: (purchaseItem.rate ?? 0).toDouble(),
              taxPercent: (purchaseItem.taxPercent ?? 0).toDouble(),
              discountPercent: (purchaseItem.discountPercent ?? 0).toDouble(),
              discountAmount: (purchaseItem.discountAmount ?? 0).toDouble(),
              purchaseTaxInclusive: purchaseItem.purchaseTaxInclusive,
              serialNumbers: purchaseItem.serialNumbers,
            );
            // Auto-select all serial numbers when returning full quantity
            if (returnItem.serialNumbers != null && returnItem.serialNumbers!.isNotEmpty) {
              returnItem.selectedSerialNumbers = List<String>.from(returnItem.serialNumbers!);
            }
            returnItems.add(returnItem);
            quantityControllers[returnItems.length - 1] = TextEditingController(
              text: availableQty % 1 == 0 ? '${availableQty.toInt()}' : '$availableQty',
            );
          }
        }

        _calculateTotal();
      });

      if (returnItems.isNotEmpty) {
        NotifySnackBar.show(
          "Invoice loaded successfully",
          SnackBarType.Success,
        );
      } else {
        NotifySnackBar.show(
          "No returnable items found in this invoice",
          SnackBarType.Fail,
        );
      }
    } else {
      // Clear previous invoice data if fetch fails
      setState(() {
        vendorId = null;
        vendorName = null;
        invoiceNumber = null;
        invoiceDate = null;
        branchName = null;
        subtotal = null;
        taxAmount = null;
        grandTotal = null;
        gstType = null;
        paymentType = null;
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();
      });
      
      NotifySnackBar.show(
        "Invoice '$invoiceNo' not found",
        SnackBarType.Fail,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        title: "Purchase Entry Search",
        centerTitle: true,
      ),
      bottomNavigationBar: _buildBottomBar(width, height),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(width * 0.04),
          child: Column(
            children: [
              _buildInvoiceNumberField(width, height),
              SizedBox(height: height * 0.02),
              if (invoiceNumber != null) _buildInvoiceDetails(width, height),
              if (invoiceNumber != null) SizedBox(height: height * 0.02),
              ...List.generate(
                returnItems.length,
                (index) => _buildReturnItemRow(index, width, height),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceNumberField(double width, double height) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: height * 0.06,
            child: SearchFieldWidget(
              controller: _invoiceNumberController,
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 5,
              ),
              backgroundColor: AppColors.whiteColor,
              hintText: 'Enter Invoice Number...',
              cursorColor: AppColors.primaryBlueColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: 0,
                ),
              ],
              onChanged: (value) {
                // Convert to uppercase
                final upperValue = value.toUpperCase();
                if (value != upperValue) {
                  final selection = _invoiceNumberController.selection;
                  _invoiceNumberController.value = TextEditingValue(
                    text: upperValue,
                    selection: selection,
                  );
                }
              },
              onClear: () {
                _invoiceNumberController.clear();
              },
            ),
          ),
        ),
        SizedBox(width: width * 0.03),
        GestureDetector(
          onTap: () {
            final invoiceNo = _invoiceNumberController.text.trim();
            if (invoiceNo.isEmpty) {
              NotifySnackBar.show(
                "Please enter invoice number",
                SnackBarType.Fail,
              );
              return;
            }
            _fetchInvoiceItems(invoiceNo);
          },
          child: Container(
            height: height * 0.06,
            padding: EdgeInsets.symmetric(horizontal: width * 0.06),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: 0,
                ),
              ],
              border: Border.all(
                color: AppColors.primaryBlueColor,
                width: 1,
              ),
            ),
            child: Center(
              child: AppText(
                text: 'Apply',
                style: appTextStyle(
                  14,
                  FontWeight.w600,
                  Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceDetails(double width, double height) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: height * 0.012),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact Header Row - Vendor, Branch, Invoice, Date
          Row(
            children: [
              // Vendor & Branch Column
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.store_outlined,
                            color: AppColors.primaryBlueColor,
                            size: 14,
                          ),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: AppText(
                            text: vendorName ?? 'N/A',
                            style: appTextStyle(12, FontWeight.w700, AppColors.primaryTextColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.business_outlined,
                            color: Colors.orange,
                            size: 14,
                          ),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: AppText(
                            text: branchName ?? 'N/A',
                            style: appTextStyle(11, FontWeight.w600, AppColors.mediumGrey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Vertical Divider
              Container(
                height: 45,
                width: 1,
                margin: EdgeInsets.symmetric(horizontal: width * 0.02),
                color: AppColors.lightGrey,
              ),
              // Invoice & Date Column
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_outlined, size: 12, color: AppColors.primaryBlueColor),
                        SizedBox(width: 4),
                        Expanded(
                          child: AppText(
                            text: invoiceNumber ?? 'N/A',
                            style: appTextStyle(11, FontWeight.w700, AppColors.primaryBlueColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 12, color: AppColors.mediumGrey),
                        SizedBox(width: 4),
                        AppText(
                          text: _formatDate(invoiceDate),
                          style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.01),
          // Compact Amount Row
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCompactAmountItem('Subtotal', '₹${subtotal?.toStringAsFixed(2) ?? '0.00'}'),
                Container(height: 20, width: 1, color: AppColors.lightGrey),
                _buildCompactAmountItem('Tax', '₹${taxAmount?.toStringAsFixed(2) ?? '0.00'}'),
                Container(height: 20, width: 1, color: AppColors.lightGrey),
                _buildCompactAmountItem('Total', '₹${grandTotal?.toStringAsFixed(2) ?? '0.00'}', isTotal: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactAmountItem(String label, String value, {bool isTotal = false}) {
    return Column(
      children: [
        AppText(
          text: label,
          style: appTextStyle(9, FontWeight.w500, AppColors.mediumGrey),
        ),
        SizedBox(height: 2),
        AppText(
          text: value,
          style: appTextStyle(
            isTotal ? 12 : 11,
            FontWeight.w700,
            isTotal ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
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
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) return imageUrl;
    if (_isLocalFile(imageUrl)) return imageUrl;
    if (imageUrl.startsWith('/')) return '${ApiEndpoint.baseUrl}$imageUrl';
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  Widget _buildReturnItemRow(int index, double width, double height) {
    final item = returnItems[index];

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.012),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Main Content Row
          Padding(
            padding: EdgeInsets.all(width * 0.03),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Image with Index Badge
                Stack(
                  children: [
                    Container(
                      width: width * 0.18,
                      height: width * 0.18,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primaryBlueColor.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                            ? _isLocalFile(item.imageUrl!)
                                ? Image.file(
                                    File(item.imageUrl!),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.primaryBlueColor,
                                      size: 28,
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: _buildImageUrl(item.imageUrl!),
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) => Image.asset(
                                      AppAssets.productPlaceholder,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Icon(
                                        Icons.inventory_2_outlined,
                                        color: AppColors.primaryBlueColor,
                                        size: 28,
                                      ),
                                    ),
                                  )
                            : Image.asset(
                                AppAssets.productPlaceholder,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  Icons.inventory_2_outlined,
                                  color: AppColors.primaryBlueColor,
                                  size: 28,
                                ),
                              ),
                      ),
                    ),

                  ],
                ),
                SizedBox(width: width * 0.03),
                // Item Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Item Name & Delete Button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: item.variantName != null && item.variantName!.isNotEmpty
                                      ? '${item.itemName?.capitalizeFirst() ?? 'Unknown Item'} (${item.variantName!.capitalizeFirst()})'
                                      : item.itemName?.capitalizeFirst() ?? 'Unknown Item',
                                  style: appTextStyle(13, FontWeight.w700, AppColors.primaryTextColor),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (item.itemCode != null && item.itemCode!.isNotEmpty)
                                  Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: AppText(
                                      text: 'Code: ${item.itemCode}',
                                      style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _removeReturnItem(index),
                            child: Container(
                              padding: EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      // Rate, Discount & GST Type Row
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AppText(
                              text: '₹${item.rate.toStringAsFixed(2)}',
                              style: appTextStyle(12, FontWeight.w700, Colors.green[700]!),
                            ),
                          ),
                          SizedBox(width: 6),
                          if (item.discountAmount > 0)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.discount_outlined, size: 10, color: Colors.red[700]),
                                  SizedBox(width: 2),
                                  AppText(
                                    text: '-₹${item.discountAmount.toStringAsFixed(2)}',
                                    style: appTextStyle(10, FontWeight.w600, Colors.red[700]!),
                                  ),
                                ],
                              ),
                            ),
                          if (item.discountAmount > 0) SizedBox(width: 6),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: item.purchaseTaxInclusive == true
                                  ? Colors.purple.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AppText(
                              text: item.purchaseTaxInclusive == true ? 'Inclusive' : 'Exclusive',
                              style: appTextStyle(
                                10,
                                FontWeight.w600,
                                item.purchaseTaxInclusive == true ? Colors.purple : Colors.orange[700]!,
                              ),
                            ),
                          ),
                          Spacer(),
                          AppText(
                            text: 'Max: ${item.maxQuantity % 1 == 0 ? item.maxQuantity.toInt() : item.maxQuantity}',
                            style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom Action Row
          Container(
            padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: height * 0.01),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                // Quantity Control
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (item.quantity > 0) {
                            setState(() {
                              item.quantity = item.quantity - 1;
                              quantityControllers[index]?.text = item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : '${item.quantity}';
                              _adjustSerialSelection(item);
                              _calculateTotal();
                            });
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(7),
                              bottomLeft: Radius.circular(7),
                            ),
                          ),
                          child: Icon(Icons.remove, size: 16, color: AppColors.primaryBlueColor),
                        ),
                      ),
                      Container(
                        width: 50,
                        child: TextField(
                          controller: quantityControllers[index] ??=
                              TextEditingController(text: item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : '${item.quantity}'),
                          keyboardType: TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: (value) {
                            final qty = double.tryParse(value);
                            if (qty != null && qty >= 0) {
                              if (qty <= item.maxQuantity) {
                                setState(() {
                                  item.quantity = qty;
                                  _adjustSerialSelection(item);
                                  _calculateTotal();
                                });
                              } else {
                                setState(() {
                                  quantityControllers[index]?.text = item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : '${item.quantity}';
                                });
                                NotifySnackBar.show(
                                  "Quantity cannot exceed ${item.maxQuantity}",
                                  SnackBarType.Fail,
                                );
                              }
                            }
                          },
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          if (item.quantity < item.maxQuantity) {
                            setState(() {
                              item.quantity = item.quantity + 1;
                              quantityControllers[index]?.text = item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : '${item.quantity}';
                              _adjustSerialSelection(item);
                              _calculateTotal();
                            });
                          } else {
                            NotifySnackBar.show(
                              "Quantity cannot exceed ${item.maxQuantity}",
                              SnackBarType.Fail,
                            );
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.only(
                              topRight: Radius.circular(7),
                              bottomRight: Radius.circular(7),
                            ),
                          ),
                          child: Icon(Icons.add, size: 16, color: AppColors.primaryBlueColor),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: width * 0.03),
                // Reason Dropdown
                Expanded(
                  child: Container(
                    height: 36,
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: item.reason,
                        hint: AppText(
                          text: 'Reason',
                          style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                        isExpanded: true,
                        isDense: true,
                        icon: Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.mediumGrey),
                        items: ['Damaged', 'Wrong Item', 'Expired', 'Quality Issue', 'Other']
                            .map((reason) => DropdownMenuItem<String>(
                                  value: reason,
                                  child: AppText(
                                    text: reason,
                                    style: appTextStyle(11, FontWeight.w500, AppColors.primaryTextColor),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            item.reason = val;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                SizedBox(width: width * 0.03),
                // Total Amount
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primaryBlueColor, AppColors.primaryBlueColor.withOpacity(0.8)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlueColor.withOpacity(0.3),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: AppText(
                    text: '₹${_calculateItemTotal(item).toStringAsFixed(2)}',
                    style: appTextStyle(12, FontWeight.w700, Colors.white),
                  ),
                ),
              ],
            ),
          ),
          // Serial Numbers Section
          if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty)
            _buildSerialNumberSection(index, item, width, height),
        ],
      ),
    );
  }

  Widget _buildSerialNumberSection(int index, PurchaseReturnItem item, double width, double height) {
    final bool isExpanded = _expandedSerialIndex == index;
    final int requiredCount = item.quantity.toInt();
    final bool allSelected = requiredCount == item.maxQuantity.toInt();
    final bool selectionComplete = item.selectedSerialNumbers.length == requiredCount;

    return Column(
      children: [
        Divider(height: 1, color: Colors.grey[300]),
        GestureDetector(
          onTap: () {
            setState(() {
              _expandedSerialIndex = isExpanded ? null : index;
            });
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.qr_code_2,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
                SizedBox(width: 8),
                AppText(
                  text: 'Serial Numbers',
                  style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                ),
                SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: selectionComplete
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: AppText(
                    text: '${item.selectedSerialNumbers.length}/$requiredCount',
                    style: appTextStyle(
                      10,
                      FontWeight.w600,
                      selectionComplete ? Colors.green[700]! : Colors.orange[700]!,
                    ),
                  ),
                ),
                Spacer(),
                Icon(
                  isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 20,
                  color: AppColors.mediumGrey,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!allSelected)
                  Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: AppText(
                      text: 'Select $requiredCount serial number${requiredCount > 1 ? 's' : ''} to return',
                      style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: item.serialNumbers!.map((sn) {
                    final isSelected = item.selectedSerialNumbers.contains(sn);
                    final canSelect = isSelected || item.selectedSerialNumbers.length < requiredCount;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            item.selectedSerialNumbers.remove(sn);
                          } else if (canSelect) {
                            item.selectedSerialNumbers.add(sn);
                          } else {
                            NotifySnackBar.show(
                              'You can only select $requiredCount serial number${requiredCount > 1 ? 's' : ''}',
                              SnackBarType.Fail,
                            );
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlueColor.withOpacity(0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : Colors.grey[300]!,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? Icons.check_circle : Icons.circle_outlined,
                              size: 16,
                              color: isSelected
                                  ? AppColors.primaryBlueColor
                                  : (canSelect ? AppColors.mediumGrey : Colors.grey[400]),
                            ),
                            SizedBox(width: 6),
                            AppText(
                              text: sn,
                              style: appTextStyle(
                                12,
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                                isSelected
                                    ? AppColors.primaryBlueColor
                                    : (canSelect ? AppColors.primaryTextColor : Colors.grey[400]!),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (allSelected)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: AppText(
                      text: 'All serial numbers will be returned',
                      style: appTextStyle(11, FontWeight.w500, Colors.green[700]!),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  double _calculateItemTotal(PurchaseReturnItem item) {
    // For inclusive items, extract base cost (without tax)
    // Round to 2dp to match API's intermediate rounding
    double costPerUnit;
    if (item.purchaseTaxInclusive == true && item.taxPercent > 0) {
      costPerUnit = double.parse((item.rate / (1 + item.taxPercent / 100)).toStringAsFixed(2));
    } else {
      costPerUnit = item.rate;
    }

    final grossAmount = double.parse((costPerUnit * item.quantity).toStringAsFixed(2));
    // Calculate discount amount for current quantity
    final discountPerUnit = item.maxQuantity > 0
        ? item.discountAmount / item.maxQuantity
        : 0.0;
    final discount = double.parse((discountPerUnit * item.quantity).toStringAsFixed(2));
    final taxableAmount = double.parse((grossAmount - discount).toStringAsFixed(2));
    final tax = double.parse((taxableAmount * (item.taxPercent / 100)).toStringAsFixed(2));
    return double.parse((taxableAmount + tax).toStringAsFixed(2));
  }

  void _showPurchaseReturnSummaryDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PurchaseReturnSummaryDialog(
        totalSubTotal: totalSubTotal,
        totalTaxAmount: totalTaxAmount,
        totalRefundAmount: totalRefundAmount,
        taxType: gstType ?? 'GST',
        onConfirm: (String selectedTaxType, String selectedPaymentMethod) {
          _submitPurchaseReturnWithPayment(selectedTaxType, selectedPaymentMethod);
        },
      ),
    );
  }

  Future<void> _submitPurchaseReturnWithPayment(String taxType, String paymentType) async {
    // Validate invoice is loaded
    if (purchaseId == null || returnItems.isEmpty) {
      NotifySnackBar.show(
        "Please load an invoice first",
        SnackBarType.Fail,
      );
      return;
    }

    // Validate at least one item has quantity > 0
    final hasValidQuantity = returnItems.any((item) => item.quantity > 0);
    if (!hasValidQuantity) {
      NotifySnackBar.show(
        "Please add at least one item with quantity greater than 0",
        SnackBarType.Fail,
      );
      return;
    }

    // Filter out items with quantity 0
    final validItems = returnItems.where((item) => item.quantity > 0).toList();
    if (validItems.isEmpty) {
      NotifySnackBar.show(
        "No items with valid quantity to return",
        SnackBarType.Fail,
      );
      return;
    }

    // Validate serial number selection
    for (var item in validItems) {
      if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
        if (item.selectedSerialNumbers.length != item.quantity.toInt()) {
          NotifySnackBar.show(
            "Please select ${item.quantity.toInt()} serial number${item.quantity.toInt() > 1 ? 's' : ''} for ${item.itemName}",
            SnackBarType.Fail,
          );
          return;
        }
      }
    }

    // Prepare items for API
    final items = validItems.map((item) {
      return PurchaseReturnItemRequest(
        purchaseItemId: item.purchaseItemId,
        itemId: item.itemId,
        quantity: item.quantity,
        reason: item.reason,
        serialNumbers: item.serialNumbers != null && item.serialNumbers!.isNotEmpty
            ? item.selectedSerialNumbers
            : null,
      );
    }).toList();

    // Create request model with new fields
    final purchaseReturnData = PurchaseReturnRequestModel(
      branchId: branchId,
      purchaseId: purchaseId,
      returnDate: DateTime.now().toIso8601String(),
      vendorId: vendorId,
      subTotal: totalSubTotal,
      taxAmount: totalTaxAmount,
      grandTotal: totalRefundAmount,
      reason: _reasonController.text.trim().isNotEmpty ? _reasonController.text.trim() : null,
      remarks: _remarksController.text.trim().isNotEmpty ? _remarksController.text.trim() : null,
      paymentType: paymentType,
      taxType: taxType,
      purchaseReturnItems: items,
    );

    // Call API
    final controller = Provider.of<PurchaseReturnController>(context, listen: false);
    final success = await controller.createPurchaseReturn(
      context: context,
      purchaseReturnData: purchaseReturnData,
    );

    if (success) {
      // Clear form after successful submission
      setState(() {
        _invoiceNumberController.clear();
        _reasonController.clear();
        _remarksController.clear();
        vendorId = null;
        purchaseId = null;
        branchId = null;
        vendorName = null;
        invoiceNumber = null;
        invoiceDate = null;
        branchName = null;
        subtotal = null;
        taxAmount = null;
        grandTotal = null;
        gstType = null;
        this.paymentType = null;
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();
        totalRefundAmount = 0.0;
        totalSubTotal = 0.0;
        totalTaxAmount = 0.0;
      });

      // Navigate back
      Navigator.pop(context);
    }
  }

  Widget _buildBottomBar(double width, double height) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.05,
        vertical: height * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Total Refund Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: 'Total Refund Amount',
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    SizedBox(height: 4),
                    AppText(
                      text: '₹${totalRefundAmount.toStringAsFixed(2)}',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
                if (returnItems.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.008,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AppText(
                      text: '${returnItems.length} Items',
                      style: appTextStyle(
                        13,
                        FontWeight.w600,
                        Colors.orange[700]!,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: height * 0.015),
            // Complete Button
            GestureDetector(
              onTap: invoiceNumber != null && returnItems.isNotEmpty
                  ? _showPurchaseReturnSummaryDialog
                  : null,
              child: Container(
                width: double.infinity,
                height: height * 0.055,
                decoration: BoxDecoration(
                  color: invoiceNumber != null && returnItems.isNotEmpty
                      ? AppColors.primaryBlueColor
                      : Colors.grey[400],
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: invoiceNumber != null && returnItems.isNotEmpty
                      ? [
                          BoxShadow(
                            color: AppColors.primaryBlueColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: width * 0.02),
                      AppText(
                        text: 'Complete Purchase Return',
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
          ],
        ),
      ),
    );
  }
}

// Purchase Return Summary Dialog Widget
class PurchaseReturnSummaryDialog extends StatefulWidget {
  final double totalSubTotal;
  final double totalTaxAmount;
  final double totalRefundAmount;
  final String taxType;
  final Function(String taxType, String paymentMethod) onConfirm;

  const PurchaseReturnSummaryDialog({
    super.key,
    required this.totalSubTotal,
    required this.totalTaxAmount,
    required this.totalRefundAmount,
    required this.taxType,
    required this.onConfirm,
  });

  @override
  State<PurchaseReturnSummaryDialog> createState() => _PurchaseReturnSummaryDialogState();
}

class _PurchaseReturnSummaryDialogState extends State<PurchaseReturnSummaryDialog> {
  String? selectedPaymentMethod;
  String? _errorMessage;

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
          maxHeight: MediaQuery.of(context).size.height * 0.75,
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
                    text: 'Purchase Return Summary',
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                Divider(color: AppColors.lightGrey, thickness: 2),
                SizedBox(height: height * 0.015),

                // Subtotal Amount
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Subtotal Amount",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    Text(
                      "₹${widget.totalSubTotal.toStringAsFixed(2)}",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),

                // Tax Amount
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Tax Amount",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    Text(
                      "₹${widget.totalTaxAmount.toStringAsFixed(2)}",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),

                // Total Refund Amount
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Total Refund Amount",
                      style: appTextStyle(
                        14,
                        FontWeight.w700,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                    Text(
                      "₹${widget.totalRefundAmount.toStringAsFixed(2)}",
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),

                Divider(color: AppColors.lightGrey, thickness: 2),

                // Payment Method Section
                Text(
                  "Payment Method",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                if (_errorMessage != null)
                  Padding(
                    padding: EdgeInsets.only(top: height * 0.008),
                    child: Text(
                      _errorMessage!,
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        Colors.red,
                      ),
                    ),
                  ),
                SizedBox(height: height * 0.015),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildPaymentMethodButton(
                      title: "Cash",
                      icon: AppAssets.cashIcon,
                      isSelected: selectedPaymentMethod == "Cash",
                      onTap: () {
                        setState(() {
                          selectedPaymentMethod = "Cash";
                          _errorMessage = null;
                        });
                      },
                    ),
                    SizedBox(width: width * 0.04),
                    _buildPaymentMethodButton(
                      title: "Credit",
                      icon: AppAssets.cardIcon,
                      isSelected: selectedPaymentMethod == "Credit",
                      onTap: () {
                        setState(() {
                          selectedPaymentMethod = "Credit";
                          _errorMessage = null;
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(height: height * 0.02),

                Divider(color: AppColors.lightGrey, thickness: 2),
                SizedBox(height: height * 0.025),

                // Action Buttons
                _buildButtons(width),
                SizedBox(height: height * 0.01),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodButton({
    required String title,
    required String icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : AppColors.hintTextColor.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            ColorFiltered(
              colorFilter: isSelected
                  ? ColorFilter.mode(
                      AppColors.primaryBlueColor,
                      BlendMode.srcIn,
                    )
                  : ColorFilter.mode(Colors.transparent, BlendMode.dst),
              child: Image.asset(
                icon,
                height: 20,
                width: 20,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(width: 10),
            AppText(
              text: title,
              style: appTextStyle(
                14,
                FontWeight.w600,
                isSelected
                    ? AppColors.primaryBlueColor
                    : AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButtons(double width) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.primaryBlueColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
          ),
          SizedBox(width: width * 0.04),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                // Check if payment method is selected
                if (selectedPaymentMethod == null || selectedPaymentMethod!.isEmpty) {
                  setState(() {
                    _errorMessage = 'Please select a payment method to proceed.';
                  });
                  return;
                }

                // Close the dialog
                Navigator.pop(context);

                // Call the confirm callback with selected values
                widget.onConfirm(widget.taxType, selectedPaymentMethod!);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Confirm Return',
                style: appTextStyle(16, FontWeight.w600, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}