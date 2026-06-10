import 'package:accounting_flutter/model/request_model/sales_request_model/sales_return_request_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/pos_sales_return.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class AddPosSaleReturnScreen extends StatefulWidget {
  const AddPosSaleReturnScreen({super.key});

  @override
  State<AddPosSaleReturnScreen> createState() => _AddPosSaleReturnScreenState();
}

class SalesReturnItem {
  static int _nextId = 0;
  final int uniqueId;
  int? productId;
  String? productName;
  int? variantId;
  String? variantName;
  double quantity;
  double maxQuantity;
  double rate;
  double tax;
  double amount; // Per-unit amount (rate + tax for exclusive, or rate for inclusive)
  String? reason;
  List<String>? serialNumbers;
  List<String> selectedSerialNumbers;

  SalesReturnItem({
    this.productId,
    this.productName,
    this.variantId,
    this.variantName,
    this.quantity = 1,
    this.maxQuantity = 0,
    this.rate = 0.0,
    this.tax = 0.0,
    this.amount = 0.0,
    this.reason,
    this.serialNumbers,
    List<String>? selectedSerialNumbers,
  }) : uniqueId = _nextId++,
       selectedSerialNumbers = selectedSerialNumbers ?? [];

  /// Display name including variant if available
  String get displayName {
    if (variantName != null && variantName!.isNotEmpty) {
      return '${productName ?? ""} - $variantName';
    }
    return productName ?? '';
  }
}

class _AddPosSaleReturnScreenState extends State<AddPosSaleReturnScreen> {
  final TextEditingController _invoiceNumberController = TextEditingController();
  List<SalesReturnItem> returnItems = [];
  double totalRefundAmount = 0.0;
  // Keyed by SalesReturnItem.uniqueId (not list index)
  Map<int, TextEditingController> quantityControllers = {};
  
  // Invoice details
  String? customerName;
  int? customerId;
  String? billNo;
  String? billDate;
  double? subtotal;
  double? tax;
  double? invoiceTotal;
  int? status;
  String? taxType; // 'Inclusive' or 'Exclusive'
  
  // Refund method
  String? selectedRefundMethod;
  
  // Serial number expansion
  int? _expandedSerialIndex;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _invoiceNumberController.dispose();
    quantityControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _removeReturnItem(int index) {
    setState(() {
      final item = returnItems[index];
      quantityControllers[item.uniqueId]?.dispose();
      quantityControllers.remove(item.uniqueId);
      returnItems.removeAt(index);
      _calculateTotal();
    });
  }

  /// Adjust serial number selection when quantity changes
  void _adjustSerialSelection(SalesReturnItem item) {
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
      // Use the per-unit amount from the invoice for accurate calculation
      totalRefundAmount = returnItems.fold(
        0.0,
        (sum, item) => sum + (item.amount * item.quantity),
      );
    });
  }

  Future<void> _submitSaleReturn() async {
    // Validate invoice is loaded
    if (billNo == null || returnItems.isEmpty) {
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

    // Validate refund method is selected
    if (selectedRefundMethod == null) {
      NotifySnackBar.show(
        "Please select a refund method",
        SnackBarType.Fail,
      );
      return;
    }

    // Validate serial number selection
    for (var item in validItems) {
      if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
        if (item.selectedSerialNumbers.length != item.quantity.toInt()) {
          NotifySnackBar.show(
            "Please select ${item.quantity.toInt()} serial number${item.quantity.toInt() > 1 ? 's' : ''} for ${item.productName}",
            SnackBarType.Fail,
          );
          return;
        }
      }
    }

    // Map refund method to int (API enum: 1=CashRefund, 2=BankTransfer, 3=CreditNote, 4=UpiRefund)
    final refundMethodMap = {
      'Cash': 1,
      'Credit Note': 3,
      'UPI': 4,
    };

    // Prepare items for API
    final items = validItems.map((item) {
      return Items(
        itemId: item.productId,
        variantId: item.variantId,
        quantity: item.quantity.toInt(),
        rate: item.rate.toInt(),
        tax: item.tax.toInt(),
        reason: item.reason,
        remarks: null,
        serialNumbers: item.serialNumbers != null && item.serialNumbers!.isNotEmpty
            ? item.selectedSerialNumbers
            : null,
      );
    }).toList();

    // Create request model
    final salesReturnData = SalesReturnRequestModel(
      returnDate: DateTime.now().toIso8601String(),
      billNo: billNo,
      refundMethod: refundMethodMap[selectedRefundMethod],
      items: items,
    );

    // Call API
    final controller = Provider.of<SalesReturnController>(context, listen: false);
    final success = await controller.createSalesReturn(
      context: context,
      salesReturnData: salesReturnData,
    );

    if (success) {
      // Clear form after successful submission
      setState(() {
        _invoiceNumberController.clear();
        customerId = null;
        customerName = null;
        billNo = null;
        billDate = null;
        subtotal = null;
        tax = null;
        invoiceTotal = null;
        status = null;
        taxType = null;
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();
        selectedRefundMethod = null;
        totalRefundAmount = 0.0;
      });

      // Navigate back to POS Sales Return screen
      Navigator.pop(context);
    }
  }

  Future<void> _fetchInvoiceItems(String invoiceNumber) async {
    final controller = Provider.of<PosInvoiceController>(context, listen: false);
    final invoice = await controller.getInvoiceDetails(
      context: context,
      invoiceId: invoiceNumber,
      showLoader: true,
    );

    if (invoice != null && invoice.items != null) {
      setState(() {
        // Store invoice details
        customerId = invoice.customerId;
        customerName = invoice.customerName;
        billNo = invoice.billNo;
        billDate = invoice.billDates;
        subtotal = invoice.subtotal;
        tax = invoice.tax;
        invoiceTotal = invoice.total;
        status = invoice.status;
        taxType = invoice.taxType; // Store tax type (Inclusive/Exclusive)
        
        // Clear existing items
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();

        // Add invoice items to return items (skip fully returned items)
        for (int i = 0; i < invoice.items!.length; i++) {
          final invoiceItem = invoice.items![i];
          // Calculate returnable quantity: quantity - returnedQuantity
          final returnedQty = invoiceItem.returnedQuantity ?? 0;
          final availableQty = (invoiceItem.quantity ?? 0) - returnedQty;
          
          // Skip items that have been fully returned
          if (availableQty <= 0) continue;
          
          // Calculate per-unit values
          final qty = invoiceItem.quantity ?? 1;
          final perUnitTax = (invoiceItem.tax ?? 0.0) / qty;
          
          // Calculate per-unit amount from API's total amount for this line item
          // This is the most accurate as it already accounts for inclusive/exclusive
          final perUnitAmount = (invoiceItem.amount ?? 0.0) / qty;
          
          final returnItem = SalesReturnItem(
            productId: invoiceItem.itemId,
            productName: invoiceItem.itemName,
            variantId: invoiceItem.variantId,
            variantName: invoiceItem.variantName,
            quantity: availableQty,
            maxQuantity: availableQty,
            rate: invoiceItem.rate ?? 0.0,
            tax: perUnitTax,
            amount: perUnitAmount,
            serialNumbers: invoiceItem.serialNumbers,
            selectedSerialNumbers: invoiceItem.serialNumbers != null
                ? List<String>.from(invoiceItem.serialNumbers!)
                : null,
          );
          returnItems.add(returnItem);
          quantityControllers[returnItem.uniqueId] = TextEditingController(
            text: availableQty % 1 == 0 ? '${availableQty.toInt()}' : availableQty.toStringAsFixed(2),
          );
        }

        _calculateTotal();
      });

      // Check if all items have been fully returned
      if (returnItems.isEmpty) {
        NotifySnackBar.show(
          "All items from this invoice have already been returned",
          SnackBarType.Fail,
        );
      } else {
        NotifySnackBar.show(
          "Invoice loaded successfully",
          SnackBarType.Success,
        );
      }
    } else {
      // Clear previous invoice data if fetch fails
      setState(() {
        customerId = null;
        customerName = null;
        billNo = null;
        billDate = null;
        subtotal = null;
        tax = null;
        invoiceTotal = null;
        taxType = null;
        status = null;
        returnItems.clear();
        quantityControllers.values.forEach((controller) => controller.dispose());
        quantityControllers.clear();
      });
      
      NotifySnackBar.show(
        "Invoice '$invoiceNumber' not found",
        SnackBarType.Fail,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        title: "Sales Return",
        centerTitle: true,
      ),
      bottomNavigationBar: _buildBottomBar(width, height),
      body: isTablet && isLandscape
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column: Invoice search + details
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        _buildInvoiceNumberField(width, height),
                        const SizedBox(height: 16),
                        if (billNo != null) _buildInvoiceDetails(width, height),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                // Right column: Return items
                Expanded(
                  flex: 5,
                  child: returnItems.isEmpty
                      ? Center(
                          child: AppText(
                            text: billNo == null
                                ? 'Enter an invoice number to load items'
                                : 'No returnable items',
                            style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(24),
                          itemCount: returnItems.length,
                          itemBuilder: (context, index) => KeyedSubtree(
                            key: ValueKey(returnItems[index].uniqueId),
                            child: _buildReturnItemRow(index, width, height),
                          ),
                        ),
                ),
              ],
            )
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 24 : width * 0.04),
                child: Column(
                  children: [
                    _buildInvoiceNumberField(width, height),
                    SizedBox(height: isTablet ? 16 : height * 0.02),
                    if (billNo != null) _buildInvoiceDetails(width, height),
                    if (billNo != null) SizedBox(height: isTablet ? 16 : height * 0.02),
                    ...List.generate(
                      returnItems.length,
                      (index) => KeyedSubtree(
                        key: ValueKey(returnItems[index].uniqueId),
                        child: _buildReturnItemRow(index, width, height),
                      ),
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
            FocusScope.of(context).unfocus();
            final invoiceNumber = _invoiceNumberController.text.trim();
            if (invoiceNumber.isEmpty) {
              NotifySnackBar.show(
                "Please enter invoice number",
                SnackBarType.Fail,
              );
              return;
            }
            _fetchInvoiceItems(invoiceNumber);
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
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryBlueColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer Info
          Row(
            children: [
              Icon(
                Icons.person_outline,
                color: AppColors.primaryBlueColor,
                size: 20,
              ),
              SizedBox(width: width * 0.02),
              AppText(
                text: 'Customer: ',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.mediumGrey,
                ),
              ),
              Expanded(
                child: AppText(
                  text: customerId == null || customerName == null
                      ? 'Walk In Customer'
                      : customerName!,
                  style: appTextStyle(
                    14,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),
          Divider(color: AppColors.lightGrey, thickness: 1),
          SizedBox(height: height * 0.015),
          // Status
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: AppColors.primaryBlueColor,
                size: 20,
              ),
              SizedBox(width: width * 0.02),
              AppText(
                text: 'Status: ',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.mediumGrey,
                ),
              ),
              AppText(
                text: _getStatusText(status),
                style: appTextStyle(
                  14,
                  FontWeight.w700,
                  _getStatusColor(status),
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),
          // Invoice Details Grid
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  'Bill No',
                  billNo ?? 'N/A',
                  width,
                ),
              ),
              SizedBox(width: width * 0.02),
              Expanded(
                child: _buildDetailItem(
                  'Date',
                  _formatDate(billDate),
                  width,
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.012),
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  'Subtotal',
                  '₹${subtotal?.toStringAsFixed(2) ?? '0.00'}',
                  width,
                ),
              ),
              SizedBox(width: width * 0.02),
              Expanded(
                child: _buildDetailItem(
                  'Tax',
                  '₹${tax?.toStringAsFixed(2) ?? '0.00'}',
                  width,
                ),
              ),
              SizedBox(width: width * 0.02),
              Expanded(
                child: _buildDetailItem(
                  'Total',
                  '₹${invoiceTotal?.toStringAsFixed(2) ?? '0.00'}',
                  width,
                  isTotal: true,
                ),
              ),
            ],
          ),
        ],
      ),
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

  Widget _buildDetailItem(
    String label,
    String value,
    double width, {
    bool isTotal = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            11,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        SizedBox(height: 4),
        AppText(
          text: value,
          style: appTextStyle(
            isTotal ? 14 : 13,
            FontWeight.w700,
            isTotal ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildReturnItemRow(int index, double width, double height) {
    final item = returnItems[index];

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.01),
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightGrey, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Column(
        children: [
          // First Row: No, Item, Qty, Rate, Delete
          Row(
            spacing: width * 0.02,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.hintTextColor),
                ),
                width: width * 0.1,
                height: 40,
                child: Center(
                  child: AppText(
                    text: '${index + 1}',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Tooltip(
                  message: item.displayName.isNotEmpty ? item.displayName : 'Item',
                  triggerMode: TooltipTriggerMode.tap,
                  showDuration: const Duration(seconds: 3),
                  child: Container(
                    height: 40,
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.centerLeft,
                    child: AppText(
                      text: item.displayName.isNotEmpty ? item.displayName : 'Item',
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        item.displayName.isNotEmpty
                            ? AppColors.primaryTextColor
                            : AppColors.mediumGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: quantityControllers[item.uniqueId] ??=
                              TextEditingController(text: '${item.quantity}'),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,

                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: "Qty",
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            final qty = double.tryParse(value);
                            if (qty != null && qty > 0) {
                              if (qty <= item.maxQuantity) {
                                setState(() {
                                  item.quantity = qty;
                                  _adjustSerialSelection(item);
                                  _calculateTotal();
                                });
                              } else {
                                setState(() {
                                  quantityControllers[item.uniqueId]?.text = item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : item.quantity.toStringAsFixed(2);
                                });
                                NotifySnackBar.show(
                                  "Quantity cannot exceed ${item.maxQuantity % 1 == 0 ? item.maxQuantity.toInt() : item.maxQuantity.toStringAsFixed(2)}",
                                  SnackBarType.Fail,
                                );
                              }
                            }
                          },
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (item.quantity < item.maxQuantity) {
                                setState(() {
                                  item.quantity++;
                                  quantityControllers[item.uniqueId]?.text =
                                      item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : item.quantity.toStringAsFixed(2);
                                  _adjustSerialSelection(item);
                                  _calculateTotal();
                                });
                              } else {
                                NotifySnackBar.show(
                                  "Quantity cannot exceed ${item.maxQuantity % 1 == 0 ? item.maxQuantity.toInt() : item.maxQuantity.toStringAsFixed(2)}",
                                  SnackBarType.Fail,
                                );
                              }
                            },
                            child: Icon(
                              Icons.keyboard_arrow_up,
                              size: 14,
                              color: AppColors.primaryTextColor,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              if (item.quantity > 1) {
                                setState(() {
                                  item.quantity--;
                                  quantityControllers[item.uniqueId]?.text =
                                      item.quantity % 1 == 0 ? '${item.quantity.toInt()}' : item.quantity.toStringAsFixed(2);
                                  _adjustSerialSelection(item);
                                  _calculateTotal();
                                });
                              }
                            },
                            child: Icon(
                              Icons.keyboard_arrow_down,
                              size: 14,
                              color: AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: AppText(
                    text: '₹${item.rate.toStringAsFixed(2)}',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          if (item.variantName != null && item.variantName!.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                left: width * 0.1 + width * 0.02,
                top: height * 0.005,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppText(
                  text: 'Variant: ${item.variantName}',
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ),
          SizedBox(height: height * 0.015),
          // Second Row: Reason Dropdown
          Row(
            children: [
              SizedBox(width: width * 0.1),
              Expanded(
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: item.reason,
                      hint: AppText(
                        text: 'Select Reason',
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      isExpanded: true,
                      isDense: true,
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.mediumGrey,
                      ),
                      items:
                          [
                                'Damaged',
                                'Wrong Item',
                                'Expired',
                                'Customer Request',
                                'Other',
                              ]
                              .map(
                                (reason) => DropdownMenuItem<String>(
                                  value: reason,
                                  child: AppText(
                                    text: reason,
                                    style: appTextStyle(
                                      12,
                                      FontWeight.w500,
                                      AppColors.primaryTextColor,
                                    ),
                                  ),
                                ),
                              )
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
              SizedBox(width: width * 0.02),
              AppText(
                text: '₹${(item.amount * item.quantity).toStringAsFixed(2)}',
                style: appTextStyle(14, FontWeight.w700, Colors.green),
              ),
              Spacer(),
              GestureDetector(
                onTap: () => _removeReturnItem(index),
                child: Image.asset(AppAssets.delete, width: width * 0.06),
              ),
            ],
          ),
          // Serial Numbers Section
          if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty)
            _buildSerialNumberSection(index, item, width, height),
        ],
      ),
    );
  }

  Widget _buildSerialNumberSection(int index, SalesReturnItem item, double width, double height) {
    final bool isExpanded = _expandedSerialIndex == index;
    final int requiredCount = item.quantity.toInt();
    final bool allSelected = requiredCount == item.maxQuantity.toInt();
    final bool selectionComplete = item.selectedSerialNumbers.length == requiredCount;

    return Column(
      children: [
        SizedBox(height: height * 0.01),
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
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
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
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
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

  Widget _buildBottomBar(double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : width * 0.05,
        vertical: isTablet ? 12 : height * 0.015,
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
            // Total and Refund Method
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
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.03,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedRefundMethod,
                      hint: AppText(
                        text: 'Refund Method',
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      isDense: true,
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.mediumGrey,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'Cash',
                          child: Row(
                            children: [
                              Image.asset(AppAssets.cashIcon, width: 20),
                              SizedBox(width: 8),
                              AppText(
                                text: 'Cash',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Credit Note',
                          child: Row(
                            children: [
                              Icon(Icons.receipt_outlined, size: 20, color: AppColors.primaryBlueColor),
                              SizedBox(width: 8),
                              AppText(
                                text: 'Credit Note',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'UPI',
                          child: Row(
                            children: [
                              Image.asset(AppAssets.upiIcon, width: 20),
                              SizedBox(width: 8),
                              AppText(
                                text: 'UPI',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() {
                          selectedRefundMethod = val;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: height * 0.015),
            // Complete Button
            GestureDetector(
              onTap: billNo != null && returnItems.isNotEmpty
                  ? _submitSaleReturn
                  : null,
              child: Container(
                width: double.infinity,
                height: height * 0.055,
                decoration: BoxDecoration(
                  color: billNo != null && returnItems.isNotEmpty
                      ? AppColors.primaryBlueColor
                      : Colors.grey[400],
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: billNo != null && returnItems.isNotEmpty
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
                  child: AppText(
                    text: 'Complete Sale Return',
                    style: appTextStyle(
                      15,
                      FontWeight.w700,
                      Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusText(int? status) {
    switch (status) {
      case 1:
        return 'Active';
      case 2:
        return 'Partially Returned';
      case 3:
        return 'Fully Returned';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(int? status) {
    switch (status) {
      case 1:
        return Colors.orange;
      case 2:
        return Colors.green;
      case 3:
        return Colors.red;
      default:
        return AppColors.mediumGrey;
    }
  }
}
