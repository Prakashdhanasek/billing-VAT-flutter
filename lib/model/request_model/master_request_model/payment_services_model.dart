class PaymentServicesModel {
  final bool? cash;
  final bool? card;
  final bool? upi;
  final bool? credit;
  final bool? split;
  final String? selectedPosTerminal;
  final String? selectedUPI;
  final String? upiDeepLinkTemplate;

  PaymentServicesModel({
    this.cash,
    this.card,
    this.upi,
    this.credit,
    this.split,
    this.selectedPosTerminal,
    this.selectedUPI,
    this.upiDeepLinkTemplate,
  });

  factory PaymentServicesModel.fromJson(Map<String, dynamic> json) {
    return PaymentServicesModel(
      cash: json['cash'] as bool?,
      card: json['card'] as bool?,
      upi: json['upi'] as bool?,
      credit: json['credit'] as bool?,
      split: json['split'] as bool?,
      selectedPosTerminal: json['selectedPosTerminal'] as String?,
      selectedUPI: json['selectedUPI'] as String?,
      upiDeepLinkTemplate: json['upiDeepLinkTemplate'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cash': cash,
      'card': card,
      'upi': upi,
      'credit': credit,
      'split': split,
      'selectedPosTerminal': selectedPosTerminal,
      'selectedUPI': selectedUPI,
      'upiDeepLinkTemplate': upiDeepLinkTemplate,
    };
  }

  PaymentServicesModel copyWith({
    bool? cash,
    bool? card,
    bool? upi,
    bool? credit,
    bool? split,
    String? selectedPosTerminal,
    String? selectedUPI,
    String? upiDeepLinkTemplate,
  }) {
    return PaymentServicesModel(
      cash: cash ?? this.cash,
      card: card ?? this.card,
      upi: upi ?? this.upi,
      credit: credit ?? this.credit,
      split: split ?? this.split,
      selectedPosTerminal: selectedPosTerminal ?? this.selectedPosTerminal,
      selectedUPI: selectedUPI ?? this.selectedUPI,
      upiDeepLinkTemplate: upiDeepLinkTemplate ?? this.upiDeepLinkTemplate,
    );
  }
}
