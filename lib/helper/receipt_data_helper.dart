import '../model/receipt_template/receipt_data_model.dart';
import '../model/response_model/master_reponse_model/get_invoice_response_model.dart';
import '../network/api_endpoint.dart';

/// Helper class to convert invoice response to receipt data
class ReceiptDataHelper {
  ReceiptDataHelper._();

  /// Convert GetInvoiceResponseModel to ReceiptData
  /// Mirrors the same logic as SaleInvoiceScreen._convertToReceiptData()
  static ReceiptData fromInvoice({
    required GetInvoiceResponseModel invoice,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? storeEmail,
    String? gstNumber,
    String? storeCode,
    String? logoPath,
    String? qrCodeData,
    bool useRegionalLanguage = false,
    bool showCashReceived = false,
    bool showCashBalance = false,
  }) {
    // Parse invoice date
    DateTime invoiceDate;
    try {
      invoiceDate = DateTime.parse(invoice.billDates ?? '');
    } catch (e) {
      invoiceDate = DateTime.now();
    }

    final invoiceItems = invoice.items ?? [];

    // Convert items — include variant names, HSN codes, regional names
    final items = invoiceItems.map((item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final rate = item.rate ?? 0.0;
      final qty = (item.quantity ?? 0).toDouble();
      final savings = (mrp - rate) * qty;

      // Use regional name if enabled and available
      String baseItemName =
          (useRegionalLanguage &&
              item.regionalName != null &&
              item.regionalName!.isNotEmpty)
          ? item.regionalName!
          : (item.itemName ?? 'Unknown Item');

      // Append variant name if available
      final variantName = item.variantName;
      final itemName = (variantName != null && variantName.isNotEmpty)
          ? '$baseItemName ($variantName)'
          : baseItemName;

      return ReceiptItemData(
        name: itemName,
        hsnCode: item.hsnCode,
        quantity: qty,
        mrp: mrp,
        rate: rate,
        amount: item.amount ?? 0.0,
        discountPercent: item.discountPercent ?? 0.0,
        discountAmount: item.discount ?? 0.0,
        taxPercent: item.taxPercent ?? 0.0,
        taxAmount: item.tax ?? 0.0,
        savings: savings > 0 ? savings : 0.0,
        serialNumbers: item.serialNumbers,
      );
    }).toList();

    // Calculate total MRP
    final totalMrp = invoiceItems.fold(0.0, (sum, item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final quantity = (item.quantity ?? 0).toDouble();
      return sum + (mrp * quantity);
    });

    // Calculate total discount (same logic as SaleInvoiceScreen._calculateTotalDiscount)
    final totalDiscount = invoiceItems.fold(0.0, (sum, item) {
      final quantity = (item.quantity ?? 0).toDouble();
      final rate = item.rate ?? 0.0;
      final discountPercent = item.discountPercent ?? 0.0;

      if (discountPercent > 0) {
        return sum + ((rate * quantity) * (discountPercent / 100));
      }
      final discountAmount = item.discount ?? 0.0;
      return sum + (discountAmount * quantity);
    });

    // Convert split payments
    List<ReceiptPaymentDetail>? splitPayments;
    if (invoice.paymentMethod == 'Split Payment' &&
        invoice.paymentDetails != null &&
        invoice.paymentDetails!.isNotEmpty) {
      splitPayments = invoice.paymentDetails!.map((p) {
        return ReceiptPaymentDetail(
          method: p.paymentMethod ?? 'Unknown',
          amount: p.amount ?? 0.0,
        );
      }).toList();
    }

    // Use store details from invoice response if available
    final invoiceStore = invoice.storeDetails;
    final resolvedStoreName =
        invoiceStore?.storeName ?? storeName ?? invoice.branchName ?? 'Store';
    final resolvedStorePhone = invoiceStore?.phone ?? storePhone;
    final resolvedStoreEmail = invoiceStore?.email ?? storeEmail;
    final resolvedGstin = invoiceStore?.gstin ?? gstNumber;

    // Resolve logo path
    final resolvedLogoPath = _resolveLogoPath(
      invoiceLogo: invoice.storeDetails?.logo ?? invoice.logoPath,
      storeLogo: logoPath,
    );

    // QR code: use from invoice response if available
    final resolvedQrCodeData = invoice.qrCodeData ??
        qrCodeData ??
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(resolvedStoreName)}&am=${(invoice.total ?? 0).toStringAsFixed(2)}&tn=Invoice${invoice.billNo ?? ''}';

    // Barcode: use from invoice response if available
    final resolvedBarcodeData = invoice.barcodeData ??
        generateBarcodeData(
          storeCode: storeCode ?? 'BLX',
          billNo: invoice.billNo ?? 'INV',
          date: invoiceDate,
          total: invoice.total ?? 0.0,
        );

    return ReceiptData(
      // Store info
      storeName: resolvedStoreName,
      storeAddress: storeAddress,
      storePhone: resolvedStorePhone,
      storeEmail: resolvedStoreEmail,
      gstNumber: resolvedGstin,
      logoPath: resolvedLogoPath,

      // Invoice info
      invoiceNumber: invoice.billNo ?? 'N/A',
      invoiceDate: invoiceDate,
      customerName: invoice.customerName?.trim(),
      customerPhone: invoice.customerPhone,
      branchName: invoice.branchName,
      cashierName: invoice.createdByUserName,

      // Items
      items: items,

      // Totals
      subtotal: invoice.subtotal ?? 0.0,
      totalMrp: totalMrp,
      totalSavings: invoice.totalSavings ?? 0.0,
      discountAmount: totalDiscount,
      invoiceDiscountAmount: invoice.discount ?? 0.0,
      invoiceDiscountPercent: invoice.invoiceDiscountPercent ?? 0.0,
      taxAmount: invoice.tax ?? 0.0,
      total: invoice.total ?? 0.0,

      // Tax breakdown
      taxType: invoice.taxType,
      cgstAmount: invoice.cgstAmount ?? 0.0,
      sgstAmount: invoice.sgstAmount ?? 0.0,
      igstAmount: invoice.igstAmount ?? 0.0,

      // Payment
      paymentMethod: invoice.paymentMethod ?? 'Cash',
      splitPayments: splitPayments,

      // Cash received / balance given (always populate; template controls visibility)
      amountReceived: invoice.cashGiven,
      changeAmount: invoice.balanceGiven,

      // Additional
      qrCodeData: resolvedQrCodeData,
      barcodeData: resolvedBarcodeData,
      customMessage: 'Thank you for shopping with us!',
    );
  }

  /// Resolve logo path from multiple sources
  static String? _resolveLogoPath({
    String? invoiceLogo,
    String? storeLogo,
  }) {
    if (invoiceLogo != null && invoiceLogo.isNotEmpty) {
      if (invoiceLogo.startsWith('http://') ||
          invoiceLogo.startsWith('https://') ||
          invoiceLogo.startsWith('/')) {
        return invoiceLogo;
      }
      return '${ApiEndpoint.baseUrl}$invoiceLogo';
    }
    // storeLogo is already resolved by the caller
    return storeLogo;
  }

  /// Generate barcode data string
  /// Format: STORECODE-BILLNO-DDMMYY-TOTAL
  static String generateBarcodeData({
    required String storeCode,
    required String billNo,
    required DateTime date,
    required double total,
  }) {
    final dateStr = '${date.day.toString().padLeft(2, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.year.toString().substring(2)}';
    final totalStr = total.toStringAsFixed(0);
    return '$storeCode-$billNo-$dateStr-$totalStr';
  }

  /// Create sample receipt data for preview
  static ReceiptData sampleData() {
    return ReceiptData(
      storeName: 'BILLEX STORE',
      storeAddress: '123 Main Street, City - 600001',
      storePhone: '+91 98765 43210',
      gstNumber: '33AABCT1234E1ZH',
      invoiceNumber: 'INV001',
      invoiceDate: DateTime.now(),
      customerName: 'John Doe',
      cashierName: 'Admin',
      items: [
        ReceiptItemData(
          name: 'Apple iPhone 15 Pro',
          quantity: 1,
          mrp: 150000,
          rate: 134999,
          amount: 134999,
          taxPercent: 18,
          taxAmount: 20583.56,
          savings: 15001,
        ),
        ReceiptItemData(
          name: 'AirPods Pro 2nd Gen',
          quantity: 2,
          mrp: 26900,
          rate: 24900,
          amount: 49800,
          taxPercent: 18,
          taxAmount: 7598.31,
          savings: 4000,
        ),
        ReceiptItemData(
          name: 'USB-C Cable',
          quantity: 3,
          mrp: 999,
          rate: 799,
          amount: 2397,
          discountPercent: 10,
          taxPercent: 18,
          taxAmount: 365.98,
          savings: 600,
        ),
      ],
      subtotal: 158566.10,
      totalMrp: 204797,
      totalSavings: 19601,
      taxAmount: 28547.85,
      total: 187196,
      taxType: 'GST',
      cgstAmount: 14273.92,
      sgstAmount: 14273.93,
      igstAmount: 0,
      paymentMethod: 'Card',
    );
  }
}
