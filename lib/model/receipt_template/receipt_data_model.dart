/// Data model to pass to receipt generator
/// Contains all information needed to generate a thermal receipt
class ReceiptData {
  // Store Information
  final String? storeName;
  final String? storeAddress;
  final String? storePhone;
  final String? storeEmail;
  final String? gstNumber;
  final String? logoPath;

  // Invoice Information
  final String invoiceNumber;
  final DateTime invoiceDate;
  final String? customerName;
  final String? customerPhone;
  final String? cashierName;
  final String? branchName;

  // Items
  final List<ReceiptItemData> items;

  // Totals
  final double subtotal;
  final double totalMrp;
  final double totalSavings;
  final double discountAmount; // Item-level discount
  final double discountPercent;
  final double invoiceDiscountAmount; // Invoice-level discount
  final double invoiceDiscountPercent;
  final double taxAmount;
  final double total;

  // Tax breakdown
  final String? taxType; // GST or IGST
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;

  // Payment
  final String paymentMethod;
  final List<ReceiptPaymentDetail>? splitPayments;
  final double? amountReceived;
  final double? changeAmount;

  // Order info
  final String? orderType;

  // Additional
  final String? qrCodeData; // UPI link or payment QR
  final String? barcodeData;
  final String? customMessage;

  const ReceiptData({
    this.storeName,
    this.storeAddress,
    this.storePhone,
    this.storeEmail,
    this.gstNumber,
    this.logoPath,
    required this.invoiceNumber,
    required this.invoiceDate,
    this.customerName,
    this.customerPhone,
    this.cashierName,
    this.branchName,
    required this.items,
    required this.subtotal,
    this.totalMrp = 0.0,
    this.totalSavings = 0.0,
    this.discountAmount = 0.0,
    this.discountPercent = 0.0,
    this.invoiceDiscountAmount = 0.0,
    this.invoiceDiscountPercent = 0.0,
    required this.taxAmount,
    required this.total,
    this.taxType,
    this.cgstAmount = 0.0,
    this.sgstAmount = 0.0,
    this.igstAmount = 0.0,
    required this.paymentMethod,
    this.splitPayments,
    this.amountReceived,
    this.changeAmount,
    this.orderType,
    this.qrCodeData,
    this.barcodeData,
    this.customMessage,
  });

  /// Calculate total items count
  int get totalItemsCount => items.length;

  /// Calculate total quantity
  double get totalQuantity => items.fold(0.0, (sum, item) => sum + item.quantity);

  /// Check if has discount (item-level)
  bool get hasDiscount => discountAmount > 0 || discountPercent > 0;

  /// Check if has invoice discount
  bool get hasInvoiceDiscount =>
      invoiceDiscountAmount > 0 || invoiceDiscountPercent > 0;

  /// Check if has savings
  bool get hasSavings => totalSavings > 0;

  /// Format invoice date
  String get formattedDate {
    final day = invoiceDate.day.toString().padLeft(2, '0');
    final month = invoiceDate.month.toString().padLeft(2, '0');
    final year = invoiceDate.year;
    final hour = invoiceDate.hour.toString().padLeft(2, '0');
    final minute = invoiceDate.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  /// Get customer display name
  String get customerDisplayName {
    if (customerName != null && customerName!.trim().isNotEmpty) {
      return customerName!;
    }
    return 'Walk-in Customer';
  }
}

/// Individual item data for receipt
class ReceiptItemData {
  final String name;
  final String? itemCode;
  final String? hsnCode;
  final double quantity;
  final double mrp;
  final double rate;
  final double amount;
  final double discountPercent;
  final double discountAmount;
  final double taxPercent;
  final double taxAmount;
  final double savings;
  final String? note;
  final List<String>? serialNumbers;

  const ReceiptItemData({
    required this.name,
    this.itemCode,
    this.hsnCode,
    required this.quantity,
    this.mrp = 0.0,
    required this.rate,
    required this.amount,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    this.taxPercent = 0.0,
    this.taxAmount = 0.0,
    this.savings = 0.0,
    this.note,
    this.serialNumbers,
  });

  /// Check if has discount
  bool get hasDiscount => discountPercent > 0 || discountAmount > 0;

  /// Truncate name to specified length
  String truncatedName(int maxLength) {
    if (name.length <= maxLength) return name;
    return '${name.substring(0, maxLength - 2)}..';
  }
}

/// Payment detail for split payments
class ReceiptPaymentDetail {
  final String method;
  final double amount;

  const ReceiptPaymentDetail({required this.method, required this.amount});
}
