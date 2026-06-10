class CustomerByIdOutstandingResponseModel {
  final num? totalCreditAmount;
  final num? totalOutstandingAmount;
  final int? totalCustomers;
  final List<OutstandingTransaction>? transactions;

  CustomerByIdOutstandingResponseModel({
    this.totalCreditAmount,
    this.totalOutstandingAmount,
    this.totalCustomers,
    this.transactions,
  });

  // Backwards compat getter
  num? get totalOutstanding => totalOutstandingAmount;

  factory CustomerByIdOutstandingResponseModel.fromJson(Map<String, dynamic> json) {
    return CustomerByIdOutstandingResponseModel(
      totalCreditAmount: json['totalCreditAmount'],
      totalOutstandingAmount: json['totalOutstandingAmount'],
      totalCustomers: json['totalCustomers'],
      transactions: json['transactions'] != null
          ? (json['transactions'] as List)
              .map((e) => OutstandingTransaction.fromJson(e))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalCreditAmount': totalCreditAmount,
      'totalOutstandingAmount': totalOutstandingAmount,
      'totalCustomers': totalCustomers,
      'transactions': transactions?.map((e) => e.toJson()).toList(),
    };
  }
}

class OutstandingTransaction {
  final int? no;
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? customerName;
  final num? debitAmount;
  final num? creditAmount;
  final num? balanceAmount;

  OutstandingTransaction({
    this.no,
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.customerName,
    this.debitAmount,
    this.creditAmount,
    this.balanceAmount,
  });

  factory OutstandingTransaction.fromJson(Map<String, dynamic> json) {
    return OutstandingTransaction(
      no: json['no'],
      invoiceDate: json['invoiceDate'],
      invoiceType: json['invoiceType'],
      invoiceNo: json['invoiceNo'],
      customerName: json['customerName'],
      debitAmount: json['debitAmount'],
      creditAmount: json['creditAmount'],
      balanceAmount: json['balanceAmount'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'no': no,
      'invoiceDate': invoiceDate,
      'invoiceType': invoiceType,
      'invoiceNo': invoiceNo,
      'customerName': customerName,
      'debitAmount': debitAmount,
      'creditAmount': creditAmount,
      'balanceAmount': balanceAmount,
    };
  }
}
