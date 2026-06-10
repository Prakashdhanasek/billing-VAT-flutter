/// Response model for GET /api/receipt-templates
class ReceiptTemplatesResponse {
  final bool? success;
  final List<ReceiptTemplateData>? data;

  ReceiptTemplatesResponse({
    this.success,
    this.data,
  });

  factory ReceiptTemplatesResponse.fromJson(Map<String, dynamic> json) {
    return ReceiptTemplatesResponse(
      success: json['success'] as bool?,
      data: (json['data'] as List<dynamic>?)
          ?.map((e) => ReceiptTemplateData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data?.map((e) => e.toJson()).toList(),
    };
  }
}

/// Individual receipt template data
class ReceiptTemplateData {
  final String? id;
  final String? name;
  final String? description;
  final String? paperSize;
  final bool? isPremium;
  final bool? isApplied;
  final TemplateDefaultSettings? defaultSettings;

  ReceiptTemplateData({
    this.id,
    this.name,
    this.description,
    this.paperSize,
    this.isPremium,
    this.isApplied,
    this.defaultSettings,
  });

  factory ReceiptTemplateData.fromJson(Map<String, dynamic> json) {
    return ReceiptTemplateData(
      id: json['id'] as String?,
      name: json['name'] as String?,
      description: json['description'] as String?,
      paperSize: json['paperSize'] as String?,
      isPremium: json['isPremium'] as bool?,
      isApplied: json['isApplied'] as bool?,
      defaultSettings: json['defaultSettings'] != null
          ? TemplateDefaultSettings.fromJson(
              json['defaultSettings'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'paperSize': paperSize,
      'isPremium': isPremium,
      'isApplied': isApplied,
      'defaultSettings': defaultSettings?.toJson(),
    };
  }
}

/// Template default settings
class TemplateDefaultSettings {
  final bool? showLogo;
  final bool? showQrCode;
  final bool? showBarcode;
  final bool? showMrp;
  final bool? showSavings;
  final bool? showTaxBreakdown;
  final bool? showAmountInWords;
  final bool? showCashReceived;
  final bool? showBalanceGiven;
  final TemplateHeaderSettings? header;
  final TemplateFooterSettings? footer;
  final TemplateItemColumns? itemColumns;

  TemplateDefaultSettings({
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

  factory TemplateDefaultSettings.fromJson(Map<String, dynamic> json) {
    return TemplateDefaultSettings(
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
          ? TemplateHeaderSettings.fromJson(
              json['header'] as Map<String, dynamic>)
          : null,
      footer: json['footer'] != null
          ? TemplateFooterSettings.fromJson(
              json['footer'] as Map<String, dynamic>)
          : null,
      itemColumns: json['itemColumns'] != null
          ? TemplateItemColumns.fromJson(
              json['itemColumns'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showLogo': showLogo,
      'showQrCode': showQrCode,
      'showBarcode': showBarcode,
      'showMrp': showMrp,
      'showSavings': showSavings,
      'showTaxBreakdown': showTaxBreakdown,
      'showAmountInWords': showAmountInWords,
      'showCashReceived': showCashReceived,
      'showBalanceGiven': showBalanceGiven,
      'header': header?.toJson(),
      'footer': footer?.toJson(),
      'itemColumns': itemColumns?.toJson(),
    };
  }
}

/// Template header settings
class TemplateHeaderSettings {
  final bool? showStoreName;
  final bool? showStoreAddress;
  final bool? showStorePhone;
  final bool? showGstNumber;
  final bool? showCustomerName;

  TemplateHeaderSettings({
    this.showStoreName,
    this.showStoreAddress,
    this.showStorePhone,
    this.showGstNumber,
    this.showCustomerName,
  });

  factory TemplateHeaderSettings.fromJson(Map<String, dynamic> json) {
    return TemplateHeaderSettings(
      showStoreName: json['showStoreName'] as bool?,
      showStoreAddress: json['showStoreAddress'] as bool?,
      showStorePhone: json['showStorePhone'] as bool?,
      showGstNumber: json['showGstNumber'] as bool?,
      showCustomerName: json['showCustomerName'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showStoreName': showStoreName,
      'showStoreAddress': showStoreAddress,
      'showStorePhone': showStorePhone,
      'showGstNumber': showGstNumber,
      'showCustomerName': showCustomerName,
    };
  }
}

/// Template footer settings
class TemplateFooterSettings {
  final bool? showThankYouMessage;
  final String? thankYouMessage;
  final bool? showReturnPolicy;
  final String? returnPolicyText;
  final String? customMessage;

  TemplateFooterSettings({
    this.showThankYouMessage,
    this.thankYouMessage,
    this.showReturnPolicy,
    this.returnPolicyText,
    this.customMessage,
  });

  factory TemplateFooterSettings.fromJson(Map<String, dynamic> json) {
    return TemplateFooterSettings(
      showThankYouMessage: json['showThankYouMessage'] as bool?,
      thankYouMessage: json['thankYouMessage'] as String?,
      showReturnPolicy: json['showReturnPolicy'] as bool?,
      returnPolicyText: json['returnPolicyText'] as String?,
      customMessage: json['customMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showThankYouMessage': showThankYouMessage,
      'thankYouMessage': thankYouMessage,
      'showReturnPolicy': showReturnPolicy,
      'returnPolicyText': returnPolicyText,
      'customMessage': customMessage,
    };
  }
}

/// Template item column settings
class TemplateItemColumns {
  final bool? showHsn;
  final bool? showMrp;
  final bool? showRate;

  TemplateItemColumns({
    this.showHsn,
    this.showMrp,
    this.showRate,
  });

  factory TemplateItemColumns.fromJson(Map<String, dynamic> json) {
    return TemplateItemColumns(
      showHsn: json['showHsn'] as bool?,
      showMrp: json['showMrp'] as bool?,
      showRate: json['showRate'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showHsn': showHsn,
      'showMrp': showMrp,
      'showRate': showRate,
    };
  }
}
