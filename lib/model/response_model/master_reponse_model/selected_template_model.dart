/// Response model for GET /api/receipt-settings (selected/applied template)
class SelectedTemplateResponse {
  final bool? success;
  final SelectedTemplateData? data;
  final String? message;

  SelectedTemplateResponse({
    this.success,
    this.data,
    this.message,
  });

  factory SelectedTemplateResponse.fromJson(Map<String, dynamic> json) {
    return SelectedTemplateResponse(
      success: json['success'] as bool?,
      data: json['data'] != null
          ? SelectedTemplateData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data?.toJson(),
      'message': message,
    };
  }
}

/// Selected template data
class SelectedTemplateData {
  final int? id;
  final String? templateId;
  final String? templateName;
  final String? description;
  final String? paperSize;
  final bool? isPremium;
  final SelectedTemplateSettings? defaultSettings;

  SelectedTemplateData({
    this.id,
    this.templateId,
    this.templateName,
    this.description,
    this.paperSize,
    this.isPremium,
    this.defaultSettings,
  });

  factory SelectedTemplateData.fromJson(Map<String, dynamic> json) {
    return SelectedTemplateData(
      id: json['id'] as int?,
      templateId: json['templateId'] as String?,
      templateName: json['templateName'] as String?,
      description: json['description'] as String?,
      paperSize: json['paperSize'] as String?,
      isPremium: json['isPremium'] as bool?,
      defaultSettings: json['defaultSettings'] != null
          ? SelectedTemplateSettings.fromJson(
              json['defaultSettings'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'templateId': templateId,
      'templateName': templateName,
      'description': description,
      'paperSize': paperSize,
      'isPremium': isPremium,
      'defaultSettings': defaultSettings?.toJson(),
    };
  }
}

/// Default settings for the selected template
class SelectedTemplateSettings {
  final bool? showLogo;
  final bool? showQrCode;
  final bool? showBarcode;
  final bool? showMrp;
  final bool? showSavings;
  final bool? showTaxBreakdown;
  final bool? showAmountInWords;
  final bool? showCashReceived;
  final bool? showBalanceGiven;
  final SelectedTemplateHeader? header;
  final SelectedTemplateFooter? footer;
  final SelectedTemplateItemColumns? itemColumns;

  SelectedTemplateSettings({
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

  factory SelectedTemplateSettings.fromJson(Map<String, dynamic> json) {
    return SelectedTemplateSettings(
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
          ? SelectedTemplateHeader.fromJson(
              json['header'] as Map<String, dynamic>)
          : null,
      footer: json['footer'] != null
          ? SelectedTemplateFooter.fromJson(
              json['footer'] as Map<String, dynamic>)
          : null,
        itemColumns: (json['itemColumns'] ??
              json['itemcolumns'] ??
              json['item_columns']) !=
            null
          ? SelectedTemplateItemColumns.fromJson(
            (json['itemColumns'] ??
              json['itemcolumns'] ??
              json['item_columns']) as Map<String, dynamic>)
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

/// Header settings
class SelectedTemplateHeader {
  final bool? showStoreName;
  final bool? showStoreAddress;
  final bool? showStorePhone;
  final bool? showGstNumber;
  final bool? showCustomerName;

  SelectedTemplateHeader({
    this.showStoreName,
    this.showStoreAddress,
    this.showStorePhone,
    this.showGstNumber,
    this.showCustomerName,
  });

  factory SelectedTemplateHeader.fromJson(Map<String, dynamic> json) {
    return SelectedTemplateHeader(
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

/// Footer settings
class SelectedTemplateFooter {
  final bool? showThankYouMessage;
  final String? thankYouMessage;
  final bool? showReturnPolicy;
  final String? returnPolicyText;
  final String? customMessage;

  SelectedTemplateFooter({
    this.showThankYouMessage,
    this.thankYouMessage,
    this.showReturnPolicy,
    this.returnPolicyText,
    this.customMessage,
  });

  factory SelectedTemplateFooter.fromJson(Map<String, dynamic> json) {
    return SelectedTemplateFooter(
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

/// Item column settings
class SelectedTemplateItemColumns {
  final bool? showHsn;
  final bool? showMrp;
  final bool? showRate;

  SelectedTemplateItemColumns({
    this.showHsn,
    this.showMrp,
    this.showRate,
  });

  factory SelectedTemplateItemColumns.fromJson(Map<String, dynamic> json) {
    final normalized = <String, dynamic>{};
    json.forEach((key, value) {
      normalized[key.toString().toLowerCase()] = value;
    });

    return SelectedTemplateItemColumns(
      showHsn: (normalized['showhsn'] ??
              normalized['show_hsn'] ??
              normalized['hsn']) as bool?,
      showMrp: (normalized['showmrp'] ??
              normalized['show_mrp'] ??
              normalized['mrp']) as bool?,
      showRate: (normalized['showrate'] ??
              normalized['show_rate'] ??
              normalized['rate']) as bool?,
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
