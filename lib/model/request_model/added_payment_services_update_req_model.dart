class PaymentServicesUpdateReqModel {
  final bool? cash;
  final bool? card;
  final bool? upi;
  final bool? credit;
  final bool? split;

  PaymentServicesUpdateReqModel({
    this.cash,
    this.card,
    this.upi,
    this.credit,
    this.split,
  });

  Map<String, dynamic> toJson() {
    return {
      'cash': cash,
      'card': card,
      'upi': upi,
      'credit': credit,
      'split': split,
    };
  }

  factory PaymentServicesUpdateReqModel.fromJson(Map<String, dynamic> json) {
    return PaymentServicesUpdateReqModel(
      cash: json['cash'],
      card: json['card'],
      upi: json['upi'],
      credit: json['credit'],
      split: json['split'],
    );
  }
}
