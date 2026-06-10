import 'receipt_template_model.dart';

/// Pre-defined receipt templates
class ReceiptTemplates {
  ReceiptTemplates._();

  /// Compact 58mm template - minimal info, fast printing
  static const compact58mm = ReceiptTemplateModel(
    id: 'compact_58mm',
    name: 'Compact 58mm',
    description: 'Minimal receipt for 58mm thermal printers. Best for quick transactions.',
    paperSize: ReceiptPaperSize.mm58,
    showLogo: false,
    showQrCode: false,
    showBarcode: false,
    showTaxBreakdown: false,
    showSavings: false,
    showMrp: false,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: false,
      showStorePhone: true,
      showGstNumber: false,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: false,
      showCashierName: false,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.compact,
      showItemCode: false,
      showHsn: false,
      showTaxPercent: false,
      showDiscount: false,
      showUnitPrice: true,
      abbreviateItemName: true,
      maxItemNameLength: 16,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: false,
      showTotalItems: true,
      showTotalQuantity: false,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: false,
      showTermsConditions: false,
      thankYouMessage: 'Thank You!',
    ),
  );

  /// Standard 58mm template - balanced info
  static const standard58mm = ReceiptTemplateModel(
    id: 'standard_58mm',
    name: 'Standard 58mm',
    description: 'Standard receipt for 58mm printers with essential details.',
    paperSize: ReceiptPaperSize.mm58,
    showLogo: false,
    showQrCode: false,
    showBarcode: true,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: false,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: false,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.twoLine,
      showItemCode: false,
      showHsn: false,
      showTaxPercent: false,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: true,
      maxItemNameLength: 20,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: false,
      showTermsConditions: false,
      thankYouMessage: 'Thank you for shopping with us!',
    ),
  );

  /// Standard 80mm template - full details
  static const standard80mm = ReceiptTemplateModel(
    id: 'standard_80mm',
    name: 'Standard 80mm',
    description: 'Full-featured receipt for 80mm printers. Most popular choice.',
    paperSize: ReceiptPaperSize.mm80,
    showLogo: true,
    showQrCode: false,
    showBarcode: true,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: true,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: true,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.singleLine,
      showItemCode: false,
      showHsn: false,
      showTaxPercent: true,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: true,
      maxItemNameLength: 24,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: true,
      showTermsConditions: false,
      thankYouMessage: 'Thank you for shopping with us!',
      returnPolicyText: 'Items can be returned within 7 days',
    ),
  );

  /// Detailed 80mm template - all information including HSN
  static const detailed80mm = ReceiptTemplateModel(
    id: 'detailed_80mm',
    name: 'Detailed 80mm',
    description: 'Comprehensive receipt with HSN codes and tax details. Best for GST compliance.',
    paperSize: ReceiptPaperSize.mm80,
    showLogo: true,
    showQrCode: true,
    showBarcode: true,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: true,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: true,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.twoLine,
      showItemCode: true,
      showHsn: true,
      showTaxPercent: true,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: false,
      maxItemNameLength: 32,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: true,
      showTermsConditions: true,
      thankYouMessage: 'Thank you for your business!\nVisit again!',
      returnPolicyText: 'Items can be returned within 7 days',
      customMessage: 'For queries: support@store.com',
    ),
  );

  /// Retail 80mm template with QR code for payments
  static const retail80mmWithQR = ReceiptTemplateModel(
    id: 'retail_80mm_qr',
    name: 'Retail 80mm with QR',
    description: '80mm receipt with UPI QR code for digital payments.',
    paperSize: ReceiptPaperSize.mm80,
    showLogo: true,
    showQrCode: true,
    showBarcode: false,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: true,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: false,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.singleLine,
      showItemCode: false,
      showHsn: false,
      showTaxPercent: true,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: true,
      maxItemNameLength: 24,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: true,
      showTermsConditions: false,
      thankYouMessage: 'Scan QR to pay via UPI',
      returnPolicyText: 'Items can be returned within 7 days',
    ),
  );

  /// Standard A4 template - standard invoice for laser/inkjet printers
  static const standardA4 = ReceiptTemplateModel(
    id: 'standard_a4',
    name: 'Standard A4',
    description: 'Standard A4 invoice for laser/inkjet printers.',
    paperSize: ReceiptPaperSize.a4,
    showLogo: true,
    showQrCode: true,
    showBarcode: true,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: true,
    showAmountInWords: true,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: false,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.singleLine,
      showItemCode: false,
      showHsn: true,
      showTaxPercent: true,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: false,
      maxItemNameLength: 40,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: true,
      showTermsConditions: false,
      thankYouMessage: 'Thank you for your business!',
      returnPolicyText: 'Returns accepted within 7 days with original invoice.',
    ),
  );

  /// Detailed A4 template - full tax breakdown and HSN codes
  static const detailedA4 = ReceiptTemplateModel(
    id: 'detailed_a4',
    name: 'Detailed A4',
    description: 'Detailed A4 invoice with full tax breakdown and HSN codes.',
    paperSize: ReceiptPaperSize.a4,
    showLogo: true,
    showQrCode: true,
    showBarcode: true,
    showTaxBreakdown: true,
    showSavings: true,
    showMrp: true,
    showAmountInWords: true,
    showCashReceived: true,
    showBalanceGiven: true,
    header: ReceiptHeaderConfig(
      showStoreName: true,
      showStoreAddress: true,
      showStorePhone: true,
      showGstNumber: true,
      showInvoiceNumber: true,
      showDateTime: true,
      showCustomerName: true,
      showCashierName: true,
      alignment: HeaderAlignment.center,
    ),
    itemConfig: ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.twoLine,
      showItemCode: true,
      showHsn: true,
      showTaxPercent: true,
      showDiscount: true,
      showUnitPrice: true,
      abbreviateItemName: false,
      maxItemNameLength: 40,
    ),
    footer: ReceiptFooterConfig(
      showSubtotal: true,
      showTotalItems: true,
      showTotalQuantity: true,
      showPaymentMethod: true,
      showThankYouMessage: true,
      showReturnPolicy: true,
      showTermsConditions: true,
      thankYouMessage: 'Thank you for your business!',
      returnPolicyText: 'Returns accepted within 7 days with original invoice.',
    ),
  );

  /// Get all available templates
  static List<ReceiptTemplateModel> get allTemplates => [
        compact58mm,
        standard58mm,
        standard80mm,
        detailed80mm,
        retail80mmWithQR,
        standardA4,
        detailedA4,
      ];

  /// Get template by ID
  static ReceiptTemplateModel? getById(String id) {
    try {
      return allTemplates.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get templates by paper size
  static List<ReceiptTemplateModel> getByPaperSize(ReceiptPaperSize size) {
    return allTemplates.where((t) => t.paperSize == size).toList();
  }
}
