/// Base model for receipt template configuration
class ReceiptTemplateModel {
  final String id;
  final String name;
  final String description;
  final ReceiptPaperSize paperSize;
  final ReceiptHeaderConfig header;
  final ReceiptItemConfig itemConfig;
  final ReceiptFooterConfig footer;
  final bool showLogo;
  final bool showQrCode;
  final bool showBarcode;
  final bool showTaxBreakdown;
  final bool showSavings;
  final bool showMrp;
  final bool showAmountInWords;
  final bool showCashReceived;
  final bool showBalanceGiven;

  const ReceiptTemplateModel({
    required this.id,
    required this.name,
    required this.description,
    required this.paperSize,
    required this.header,
    required this.itemConfig,
    required this.footer,
    this.showLogo = false,
    this.showQrCode = false,
    this.showBarcode = true,
    this.showTaxBreakdown = true,
    this.showSavings = true,
    this.showMrp = true,
    this.showAmountInWords = false,
    this.showCashReceived = false,
    this.showBalanceGiven = false,
  });

  factory ReceiptTemplateModel.fromJson(Map<String, dynamic> json) {
    return ReceiptTemplateModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      paperSize: ReceiptPaperSize.fromString(json['paperSize'] as String?),
      header: ReceiptHeaderConfig.fromJson(
        json['header'] as Map<String, dynamic>? ?? {},
      ),
      itemConfig: ReceiptItemConfig.fromJson(
        json['itemConfig'] as Map<String, dynamic>? ?? {},
      ),
      footer: ReceiptFooterConfig.fromJson(
        json['footer'] as Map<String, dynamic>? ?? {},
      ),
      showLogo: json['showLogo'] as bool? ?? false,
      showQrCode: json['showQrCode'] as bool? ?? false,
      showBarcode: json['showBarcode'] as bool? ?? true,
      showTaxBreakdown: json['showTaxBreakdown'] as bool? ?? true,
      showSavings: json['showSavings'] as bool? ?? true,
      showMrp: json['showMrp'] as bool? ?? true,
      showAmountInWords: json['showAmountInWords'] as bool? ?? false,
      showCashReceived: json['showCashReceived'] as bool? ?? false,
      showBalanceGiven: json['showBalanceGiven'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'paperSize': paperSize.value,
      'header': header.toJson(),
      'itemConfig': itemConfig.toJson(),
      'footer': footer.toJson(),
      'showLogo': showLogo,
      'showQrCode': showQrCode,
      'showBarcode': showBarcode,
      'showTaxBreakdown': showTaxBreakdown,
      'showSavings': showSavings,
      'showMrp': showMrp,
      'showAmountInWords': showAmountInWords,
      'showCashReceived': showCashReceived,
      'showBalanceGiven': showBalanceGiven,
    };
  }

  ReceiptTemplateModel copyWith({
    String? id,
    String? name,
    String? description,
    ReceiptPaperSize? paperSize,
    ReceiptHeaderConfig? header,
    ReceiptItemConfig? itemConfig,
    ReceiptFooterConfig? footer,
    bool? showLogo,
    bool? showQrCode,
    bool? showBarcode,
    bool? showTaxBreakdown,
    bool? showSavings,
    bool? showMrp,
    bool? showAmountInWords,
    bool? showCashReceived,
    bool? showBalanceGiven,
  }) {
    return ReceiptTemplateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      paperSize: paperSize ?? this.paperSize,
      header: header ?? this.header,
      itemConfig: itemConfig ?? this.itemConfig,
      footer: footer ?? this.footer,
      showLogo: showLogo ?? this.showLogo,
      showQrCode: showQrCode ?? this.showQrCode,
      showBarcode: showBarcode ?? this.showBarcode,
      showTaxBreakdown: showTaxBreakdown ?? this.showTaxBreakdown,
      showSavings: showSavings ?? this.showSavings,
      showMrp: showMrp ?? this.showMrp,
      showAmountInWords: showAmountInWords ?? this.showAmountInWords,
      showCashReceived: showCashReceived ?? this.showCashReceived,
      showBalanceGiven: showBalanceGiven ?? this.showBalanceGiven,
    );
  }
}

/// Paper size configuration for thermal printers
enum ReceiptPaperSize {
  mm58('58mm', 384, 48), // 58mm = ~384 dots at 203 DPI, ~48 chars
  mm80('80mm', 576, 64), // 80mm = ~576 dots at 203 DPI, ~64 chars
  a4('A4', 595, 80); // A4 = ~595 dots (72 DPI), ~80 chars

  final String value;
  final int dotsWidth;
  final int maxCharsPerLine;

  const ReceiptPaperSize(this.value, this.dotsWidth, this.maxCharsPerLine);

  static ReceiptPaperSize fromString(String? value) {
    switch (value) {
      case '58mm':
        return ReceiptPaperSize.mm58;
      case 'A4':
        return ReceiptPaperSize.a4;
      case '80mm':
      default:
        return ReceiptPaperSize.mm80;
    }
  }
}

/// Header configuration for receipt
class ReceiptHeaderConfig {
  final bool showStoreName;
  final bool showStoreAddress;
  final bool showStorePhone;
  final bool showGstNumber;
  final bool showInvoiceNumber;
  final bool showDateTime;
  final bool showCustomerName;
  final bool showCashierName;
  final HeaderAlignment alignment;

  const ReceiptHeaderConfig({
    this.showStoreName = true,
    this.showStoreAddress = true,
    this.showStorePhone = true,
    this.showGstNumber = true,
    this.showInvoiceNumber = true,
    this.showDateTime = true,
    this.showCustomerName = true,
    this.showCashierName = false,
    this.alignment = HeaderAlignment.center,
  });

  factory ReceiptHeaderConfig.fromJson(Map<String, dynamic> json) {
    return ReceiptHeaderConfig(
      showStoreName: json['showStoreName'] as bool? ?? true,
      showStoreAddress: json['showStoreAddress'] as bool? ?? true,
      showStorePhone: json['showStorePhone'] as bool? ?? true,
      showGstNumber: json['showGstNumber'] as bool? ?? true,
      showInvoiceNumber: json['showInvoiceNumber'] as bool? ?? true,
      showDateTime: json['showDateTime'] as bool? ?? true,
      showCustomerName: json['showCustomerName'] as bool? ?? true,
      showCashierName: json['showCashierName'] as bool? ?? false,
      alignment: HeaderAlignment.fromString(json['alignment'] as String?),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showStoreName': showStoreName,
      'showStoreAddress': showStoreAddress,
      'showStorePhone': showStorePhone,
      'showGstNumber': showGstNumber,
      'showInvoiceNumber': showInvoiceNumber,
      'showDateTime': showDateTime,
      'showCustomerName': showCustomerName,
      'showCashierName': showCashierName,
      'alignment': alignment.value,
    };
  }

  ReceiptHeaderConfig copyWith({
    bool? showStoreName,
    bool? showStoreAddress,
    bool? showStorePhone,
    bool? showGstNumber,
    bool? showInvoiceNumber,
    bool? showDateTime,
    bool? showCustomerName,
    bool? showCashierName,
    HeaderAlignment? alignment,
  }) {
    return ReceiptHeaderConfig(
      showStoreName: showStoreName ?? this.showStoreName,
      showStoreAddress: showStoreAddress ?? this.showStoreAddress,
      showStorePhone: showStorePhone ?? this.showStorePhone,
      showGstNumber: showGstNumber ?? this.showGstNumber,
      showInvoiceNumber: showInvoiceNumber ?? this.showInvoiceNumber,
      showDateTime: showDateTime ?? this.showDateTime,
      showCustomerName: showCustomerName ?? this.showCustomerName,
      showCashierName: showCashierName ?? this.showCashierName,
      alignment: alignment ?? this.alignment,
    );
  }
}

enum HeaderAlignment {
  left('left'),
  center('center'),
  right('right');

  final String value;
  const HeaderAlignment(this.value);

  static HeaderAlignment fromString(String? value) {
    switch (value) {
      case 'left':
        return HeaderAlignment.left;
      case 'right':
        return HeaderAlignment.right;
      case 'center':
      default:
        return HeaderAlignment.center;
    }
  }
}

/// Item display configuration
class ReceiptItemConfig {
  final ItemDisplayStyle displayStyle;
  final bool showItemCode;
  final bool showHsn;
  final bool showTaxPercent;
  final bool showDiscount;
  final bool showUnitPrice;
  final bool showMrp;
  final bool showRate;
  final bool showAmount;
  final bool abbreviateItemName;
  final int maxItemNameLength;

  const ReceiptItemConfig({
    this.displayStyle = ItemDisplayStyle.singleLine,
    this.showItemCode = false,
    this.showHsn = false,
    this.showTaxPercent = false,
    this.showDiscount = true,
    this.showUnitPrice = true,
    this.showMrp = true,
    this.showRate = true,
    this.showAmount = true,
    this.abbreviateItemName = true,
    this.maxItemNameLength = 20,
  });

  factory ReceiptItemConfig.fromJson(Map<String, dynamic> json) {
    return ReceiptItemConfig(
      displayStyle: ItemDisplayStyle.fromString(json['displayStyle'] as String?),
      showItemCode: json['showItemCode'] as bool? ?? false,
      showHsn: json['showHsn'] as bool? ?? false,
      showTaxPercent: json['showTaxPercent'] as bool? ?? false,
      showDiscount: json['showDiscount'] as bool? ?? true,
      showUnitPrice: json['showUnitPrice'] as bool? ?? true,
      showMrp: json['showMrp'] as bool? ?? true,
      showRate: json['showRate'] as bool? ?? true,
      showAmount: json['showAmount'] as bool? ?? true,
      abbreviateItemName: json['abbreviateItemName'] as bool? ?? true,
      maxItemNameLength: json['maxItemNameLength'] as int? ?? 20,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'displayStyle': displayStyle.value,
      'showItemCode': showItemCode,
      'showHsn': showHsn,
      'showTaxPercent': showTaxPercent,
      'showDiscount': showDiscount,
      'showUnitPrice': showUnitPrice,
      'showMrp': showMrp,
      'showRate': showRate,
      'showAmount': showAmount,
      'abbreviateItemName': abbreviateItemName,
      'maxItemNameLength': maxItemNameLength,
    };
  }

  ReceiptItemConfig copyWith({
    ItemDisplayStyle? displayStyle,
    bool? showItemCode,
    bool? showHsn,
    bool? showTaxPercent,
    bool? showDiscount,
    bool? showUnitPrice,
    bool? showMrp,
    bool? showRate,
    bool? showAmount,
    bool? abbreviateItemName,
    int? maxItemNameLength,
  }) {
    return ReceiptItemConfig(
      displayStyle: displayStyle ?? this.displayStyle,
      showItemCode: showItemCode ?? this.showItemCode,
      showHsn: showHsn ?? this.showHsn,
      showTaxPercent: showTaxPercent ?? this.showTaxPercent,
      showDiscount: showDiscount ?? this.showDiscount,
      showUnitPrice: showUnitPrice ?? this.showUnitPrice,
      showMrp: showMrp ?? this.showMrp,
      showRate: showRate ?? this.showRate,
      showAmount: showAmount ?? this.showAmount,
      abbreviateItemName: abbreviateItemName ?? this.abbreviateItemName,
      maxItemNameLength: maxItemNameLength ?? this.maxItemNameLength,
    );
  }
}

/// How items are displayed on receipt
enum ItemDisplayStyle {
  singleLine('single_line'),     // Item Name    Qty x Rate    Amount
  twoLine('two_line'),           // Line 1: Item Name
                                  // Line 2: Qty x Rate = Amount
  compact('compact');             // Abbreviated, minimal info

  final String value;
  const ItemDisplayStyle(this.value);

  static ItemDisplayStyle fromString(String? value) {
    switch (value) {
      case 'two_line':
        return ItemDisplayStyle.twoLine;
      case 'compact':
        return ItemDisplayStyle.compact;
      case 'single_line':
      default:
        return ItemDisplayStyle.singleLine;
    }
  }
}

/// Footer configuration for receipt
class ReceiptFooterConfig {
  final bool showSubtotal;
  final bool showTotalItems;
  final bool showTotalQuantity;
  final bool showPaymentMethod;
  final bool showThankYouMessage;
  final bool showReturnPolicy;
  final bool showTermsConditions;
  final String? customMessage;
  final String? thankYouMessage;
  final String? returnPolicyText;

  const ReceiptFooterConfig({
    this.showSubtotal = true,
    this.showTotalItems = true,
    this.showTotalQuantity = true,
    this.showPaymentMethod = true,
    this.showThankYouMessage = true,
    this.showReturnPolicy = false,
    this.showTermsConditions = false,
    this.customMessage,
    this.thankYouMessage = 'Thank you for shopping with us!',
    this.returnPolicyText = 'Returns accepted within 7 days with receipt.',
  });

  factory ReceiptFooterConfig.fromJson(Map<String, dynamic> json) {
    return ReceiptFooterConfig(
      showSubtotal: json['showSubtotal'] as bool? ?? true,
      showTotalItems: json['showTotalItems'] as bool? ?? true,
      showTotalQuantity: json['showTotalQuantity'] as bool? ?? true,
      showPaymentMethod: json['showPaymentMethod'] as bool? ?? true,
      showThankYouMessage: json['showThankYouMessage'] as bool? ?? true,
      showReturnPolicy: json['showReturnPolicy'] as bool? ?? false,
      showTermsConditions: json['showTermsConditions'] as bool? ?? false,
      customMessage: json['customMessage'] as String?,
      thankYouMessage: json['thankYouMessage'] as String? ?? 'Thank you for shopping with us!',
      returnPolicyText: json['returnPolicyText'] as String? ?? 'Returns accepted within 7 days with receipt.',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showSubtotal': showSubtotal,
      'showTotalItems': showTotalItems,
      'showTotalQuantity': showTotalQuantity,
      'showPaymentMethod': showPaymentMethod,
      'showThankYouMessage': showThankYouMessage,
      'showReturnPolicy': showReturnPolicy,
      'showTermsConditions': showTermsConditions,
      'customMessage': customMessage,
      'thankYouMessage': thankYouMessage,
      'returnPolicyText': returnPolicyText,
    };
  }

  ReceiptFooterConfig copyWith({
    bool? showSubtotal,
    bool? showTotalItems,
    bool? showTotalQuantity,
    bool? showPaymentMethod,
    bool? showThankYouMessage,
    bool? showReturnPolicy,
    bool? showTermsConditions,
    String? customMessage,
    String? thankYouMessage,
    String? returnPolicyText,
  }) {
    return ReceiptFooterConfig(
      showSubtotal: showSubtotal ?? this.showSubtotal,
      showTotalItems: showTotalItems ?? this.showTotalItems,
      showTotalQuantity: showTotalQuantity ?? this.showTotalQuantity,
      showPaymentMethod: showPaymentMethod ?? this.showPaymentMethod,
      showThankYouMessage: showThankYouMessage ?? this.showThankYouMessage,
      showReturnPolicy: showReturnPolicy ?? this.showReturnPolicy,
      showTermsConditions: showTermsConditions ?? this.showTermsConditions,
      customMessage: customMessage ?? this.customMessage,
      thankYouMessage: thankYouMessage ?? this.thankYouMessage,
      returnPolicyText: returnPolicyText ?? this.returnPolicyText,
    );
  }
}
