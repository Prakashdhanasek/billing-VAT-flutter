class GetLedgerDetailModel {
  int? ledgerId;
  String? ledgerTitle;
  String? accountGroupName;
  double? openingBalance;
  double? closingBalance;
  List<LedgerTransaction>? transactions;

  GetLedgerDetailModel({
    this.ledgerId,
    this.ledgerTitle,
    this.accountGroupName,
    this.openingBalance,
    this.closingBalance,
    this.transactions,
  });

  factory GetLedgerDetailModel.fromJson(Map<String, dynamic> json) {
    return GetLedgerDetailModel(
      ledgerId: json['ledgerId'] as int?,
      ledgerTitle: json['ledgerTitle'] as String?,
      accountGroupName: json['accountGroupName'] as String?,
      openingBalance: (json['openingBalance'] as num?)?.toDouble(),
      closingBalance: (json['closingBalance'] as num?)?.toDouble(),
      transactions: (json['transactions'] as List<dynamic>?)
          ?.map((e) => LedgerTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ledgerId': ledgerId,
      'ledgerTitle': ledgerTitle,
      'accountGroupName': accountGroupName,
      'openingBalance': openingBalance,
      'closingBalance': closingBalance,
      'transactions': transactions?.map((e) => e.toJson()).toList(),
    };
  }
}

class LedgerTransaction {
  int? no;
  DateTime? invoiceDate;
  String? particular;
  String? invoiceType;
  String? invoiceNumber;
  double? debitAmount;
  double? creditAmount;
  double? balanceAmount;

  LedgerTransaction({
    this.no,
    this.invoiceDate,
    this.particular,
    this.invoiceType,
    this.invoiceNumber,
    this.debitAmount,
    this.creditAmount,
    this.balanceAmount,
  });

  factory LedgerTransaction.fromJson(Map<String, dynamic> json) {
    return LedgerTransaction(
      no: json['no'] as int?,
      invoiceDate: json['invoiceDate'] != null
          ? DateTime.parse(json['invoiceDate'] as String)
          : null,
      particular: json['particular'] as String?,
      invoiceType: json['invoiceType'] as String?,
      invoiceNumber: json['invoiceNumber'] as String?,
      debitAmount: (json['debitAmount'] as num?)?.toDouble(),
      creditAmount: (json['creditAmount'] as num?)?.toDouble(),
      balanceAmount: (json['balanceAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'no': no,
      'invoiceDate': invoiceDate?.toIso8601String(),
      'particular': particular,
      'invoiceType': invoiceType,
      'invoiceNumber': invoiceNumber,
      'debitAmount': debitAmount,
      'creditAmount': creditAmount,
      'balanceAmount': balanceAmount,
    };
  }
}
