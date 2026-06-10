/// Request model for PUT /api/receipt-settings
class UpdateReceiptSettingsRequestModel {
  final String? templateId;
  final String? paperSize;
  final ReceiptDefaultSettings? defaultSettings;

  UpdateReceiptSettingsRequestModel({
    this.templateId,
    this.paperSize,
    this.defaultSettings,
  });

  factory UpdateReceiptSettingsRequestModel.fromJson(Map<String, dynamic> json) {
    return UpdateReceiptSettingsRequestModel(
      templateId: json['templateId'] as String?,
      paperSize: json['paperSize'] as String?,
      defaultSettings: json['defaultSettings'] != null
          ? ReceiptDefaultSettings.fromJson(
              json['defaultSettings'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (templateId != null) 'templateId': templateId,
      if (paperSize != null) 'paperSize': paperSize,
      if (defaultSettings != null) 'defaultSettings': defaultSettings?.toJson(),
    };
  }
}

/// Default settings for receipt
class ReceiptDefaultSettings {
  final bool? showLogo;
  final bool? showQrCode;
  final bool? showBarcode;
  final bool? showMrp;
  final bool? showSavings;
  final bool? showTaxBreakdown;
  final bool? showAmountInWords;
  final bool? showCashReceived;
  final bool? showBalanceGiven;
  final ReceiptHeaderSettings? header;
  final ReceiptFooterSettings? footer;
  final ReceiptItemColumnSettings? itemColumns;

  ReceiptDefaultSettings({
    this.showLogo,
    this.showQrCode,
    this.showBarcode,
    this.showMrp,
    this.showSavings,
    this.showTaxBreakdown,
    this.showAmountInWords,
    this.showCashReceived,
    this.showBalanceGiven,
    this.header,
    this.footer,
    this.itemColumns,
  });

  factory ReceiptDefaultSettings.fromJson(Map<String, dynamic> json) {
    return ReceiptDefaultSettings(
      showLogo: json['showLogo'] as bool?,
      showQrCode: json['showQrCode'] as bool?,
      showBarcode: json['showBarcode'] as bool?,
      showMrp: json['showMrp'] as bool?,
      showSavings: json['showSavings'] as bool?,
      showTaxBreakdown: json['showTaxBreakdown'] as bool?,
      showAmountInWords: json['showAmountInWords'] as bool?,
      showCashReceived: json['showCashReceived'] as bool?,
      showBalanceGiven: json['showBalanceGiven'] as bool?,
      header: json['header'] != null
          ? ReceiptHeaderSettings.fromJson(json['header'] as Map<String, dynamic>)
          : null,
      footer: json['footer'] != null
          ? ReceiptFooterSettings.fromJson(json['footer'] as Map<String, dynamic>)
          : null,
      itemColumns: json['itemColumns'] != null
          ? ReceiptItemColumnSettings.fromJson(
              json['itemColumns'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (showLogo != null) 'showLogo': showLogo,
      if (showQrCode != null) 'showQrCode': showQrCode,
      if (showBarcode != null) 'showBarcode': showBarcode,
      if (showMrp != null) 'showMrp': showMrp,
      if (showSavings != null) 'showSavings': showSavings,
      if (showTaxBreakdown != null) 'showTaxBreakdown': showTaxBreakdown,
      if (showAmountInWords != null) 'showAmountInWords': showAmountInWords,
      if (showCashReceived != null) 'showCashReceived': showCashReceived,
      if (showBalanceGiven != null) 'showBalanceGiven': showBalanceGiven,
      if (header != null) 'header': header?.toJson(),
      if (footer != null) 'footer': footer?.toJson(),
      if (itemColumns != null) 'itemColumns': itemColumns?.toJson(),
    };
  }
}

/// Header settings for receipt
class ReceiptHeaderSettings {
  final bool? showStoreName;
  final bool? showStoreAddress;
  final bool? showStorePhone;
  final bool? showGstNumber;
  final bool? showCustomerName;

  ReceiptHeaderSettings({
    this.showStoreName,
    this.showStoreAddress,
    this.showStorePhone,
    this.showGstNumber,
    this.showCustomerName,
  });

  factory ReceiptHeaderSettings.fromJson(Map<String, dynamic> json) {
    return ReceiptHeaderSettings(
      showStoreName: json['showStoreName'] as bool?,
      showStoreAddress: json['showStoreAddress'] as bool?,
      showStorePhone: json['showStorePhone'] as bool?,
      showGstNumber: json['showGstNumber'] as bool?,
      showCustomerName: json['showCustomerName'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (showStoreName != null) 'showStoreName': showStoreName,
      if (showStoreAddress != null) 'showStoreAddress': showStoreAddress,
      if (showStorePhone != null) 'showStorePhone': showStorePhone,
      if (showGstNumber != null) 'showGstNumber': showGstNumber,
      if (showCustomerName != null) 'showCustomerName': showCustomerName,
    };
  }
}

/// Footer settings for receipt
class ReceiptFooterSettings {
  final bool? showThankYouMessage;
  final String? thankYouMessage;
  final bool? showReturnPolicy;
  final String? returnPolicyText;
  final String? customMessage;

  ReceiptFooterSettings({
    this.showThankYouMessage,
    this.thankYouMessage,
    this.showReturnPolicy,
    this.returnPolicyText,
    this.customMessage,
  });

  factory ReceiptFooterSettings.fromJson(Map<String, dynamic> json) {
    return ReceiptFooterSettings(
      showThankYouMessage: json['showThankYouMessage'] as bool?,
      thankYouMessage: json['thankYouMessage'] as String?,
      showReturnPolicy: json['showReturnPolicy'] as bool?,
      returnPolicyText: json['returnPolicyText'] as String?,
      customMessage: json['customMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (showThankYouMessage != null) 'showThankYouMessage': showThankYouMessage,
      if (thankYouMessage != null) 'thankYouMessage': thankYouMessage,
      if (showReturnPolicy != null) 'showReturnPolicy': showReturnPolicy,
      if (returnPolicyText != null) 'returnPolicyText': returnPolicyText,
      'customMessage': customMessage, // Always include to debug
    };
  }
}

/// Item column settings for receipt
class ReceiptItemColumnSettings {
  final bool? showHsn;
  final bool? showMrp;
  final bool? showRate;

  ReceiptItemColumnSettings({
    this.showHsn,
    this.showMrp,
    this.showRate,
  });

  factory ReceiptItemColumnSettings.fromJson(Map<String, dynamic> json) {
    return ReceiptItemColumnSettings(
      showHsn: json['showHsn'] as bool?,
      showMrp: json['showMrp'] as bool?,
      showRate: json['showRate'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (showHsn != null) 'showHsn': showHsn,
      if (showMrp != null) 'showMrp': showMrp,
      if (showRate != null) 'showRate': showRate,
    };
  }
}
