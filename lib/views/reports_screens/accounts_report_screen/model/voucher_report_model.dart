class VoucherReportModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final String? voucherType;
  final int? ledgerId;
  final String? ledgerName;
  final num? totalPaymentAmount;
  final num? totalReceiptAmount;
  final List<VoucherReportRow> rows;

  VoucherReportModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.voucherType,
    this.ledgerId,
    this.ledgerName,
    this.totalPaymentAmount,
    this.totalReceiptAmount,
    required this.rows,
  });

  factory VoucherReportModel.fromJson(Map<String, dynamic> json) {
    return VoucherReportModel(
      fromDate: json['fromDate']?.toString(),
      toDate: json['toDate']?.toString(),
      branchId: (json['branchId'] as num?)?.toInt(),
      voucherType: json['voucherType']?.toString(),
      ledgerId: (json['ledgerId'] as num?)?.toInt(),
      ledgerName: json['ledgerName']?.toString(),
      totalPaymentAmount: json['totalPaymentAmount'] as num?,
      totalReceiptAmount: json['totalReceiptAmount'] as num?,
      rows: (json['rows'] as List<dynamic>?)
              ?.map((e) => VoucherReportRow.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class VoucherReportRow {
  final int? slNo;
  final String? voucherType;
  final int? voucherId;
  final String? voucherNo;
  final String? voucherDate;
  final String? paymentMethod;
  final String? branchName;
  final num? totalAmount;
  final String? remarks;
  final List<VoucherReportEntry> entries;

  VoucherReportRow({
    this.slNo,
    this.voucherType,
    this.voucherId,
    this.voucherNo,
    this.voucherDate,
    this.paymentMethod,
    this.branchName,
    this.totalAmount,
    this.remarks,
    required this.entries,
  });

  factory VoucherReportRow.fromJson(Map<String, dynamic> json) {
    return VoucherReportRow(
      slNo: (json['slNo'] as num?)?.toInt(),
      voucherType: json['voucherType']?.toString(),
      voucherId: (json['voucherId'] as num?)?.toInt(),
      voucherNo: json['voucherNo']?.toString(),
      voucherDate: json['voucherDate']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
      branchName: json['branchName']?.toString(),
      totalAmount: json['totalAmount'] as num?,
      remarks: json['remarks']?.toString(),
      entries: (json['entries'] as List<dynamic>?)
              ?.map((e) => VoucherReportEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class VoucherReportEntry {
  final String? ledgerName;
  final String? narration;
  final num? amount;

  VoucherReportEntry({this.ledgerName, this.narration, this.amount});

  factory VoucherReportEntry.fromJson(Map<String, dynamic> json) {
    return VoucherReportEntry(
      ledgerName: json['ledgerName']?.toString(),
      narration: json['narration']?.toString(),
      amount: json['amount'] as num?,
    );
  }
}
