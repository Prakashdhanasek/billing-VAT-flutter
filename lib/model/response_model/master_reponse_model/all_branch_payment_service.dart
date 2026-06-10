class AllBranchPaymentServiceResponse {
  final PaymentSettings? storeDefaults;
  final List<BranchPaymentService>? branches;

  AllBranchPaymentServiceResponse({this.storeDefaults, this.branches});

  factory AllBranchPaymentServiceResponse.fromJson(Map<String, dynamic> json) {
    return AllBranchPaymentServiceResponse(
      storeDefaults: json['storeDefaults'] != null
          ? PaymentSettings.fromJson(json['storeDefaults'])
          : null,
      branches: json['branches'] != null
          ? (json['branches'] as List)
                .map((e) => BranchPaymentService.fromJson(e))
                .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'storeDefaults': storeDefaults?.toJson(),
      'branches': branches?.map((e) => e.toJson()).toList(),
    };
  }
}

class BranchPaymentService {
  final int? branchId;
  final String? branchName;
  final String? branchCode;
  final bool? hasOwnSettings;
  final PaymentSettings? settings;
  final String? selectedPosTerminal;
  final String? selectedUPI;

  BranchPaymentService({
    this.branchId,
    this.branchName,
    this.branchCode,
    this.hasOwnSettings,
    this.settings,
    this.selectedPosTerminal,
    this.selectedUPI,
  });

  factory BranchPaymentService.fromJson(Map<String, dynamic> json) {
    return BranchPaymentService(
      branchId: json['branchId'],
      branchName: json['branchName'],
      branchCode: json['branchCode'],
      hasOwnSettings: json['hasOwnSettings'],
      settings: json['settings'] != null
          ? PaymentSettings.fromJson(json['settings'])
          : null,
      selectedPosTerminal: json['selectedPosTerminal'],
      selectedUPI: json['selectedUPI'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'branchName': branchName,
      'branchCode': branchCode,
      'hasOwnSettings': hasOwnSettings,
      'settings': settings?.toJson(),
      'selectedPosTerminal': selectedPosTerminal,
      'selectedUPI': selectedUPI,
    };
  }
}

class PaymentSettings {
  final bool? cash;
  final bool? card;
  final bool? upi;
  final bool? credit;
  final bool? split;

  PaymentSettings({this.cash, this.card, this.upi, this.credit, this.split});

  factory PaymentSettings.fromJson(Map<String, dynamic> json) {
    return PaymentSettings(
      cash: json['cash'],
      card: json['card'],
      upi: json['upi'],
      credit: json['credit'],
      split: json['split'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cash': cash,
      'card': card,
      'upi': upi,
      'credit': credit,
      'split': split,
    };
  }
}
