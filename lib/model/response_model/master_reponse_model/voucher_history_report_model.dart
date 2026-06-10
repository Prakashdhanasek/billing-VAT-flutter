class VoucherHistoryReportModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final String? voucherType;
  final num? totalPaymentAmount;
  final num? totalReceiptAmount;
  final List<VoucherHistoryRow>? rows;

  VoucherHistoryReportModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.voucherType,
    this.totalPaymentAmount,
    this.totalReceiptAmount,
    this.rows,
  });

  factory VoucherHistoryReportModel.fromJson(Map<String, dynamic> json) {
    return VoucherHistoryReportModel(
      fromDate: json['fromDate']?.toString(),
      toDate: json['toDate']?.toString(),
      branchId: (json['branchId'] as num?)?.toInt(),
      voucherType: json['voucherType']?.toString(),
      totalPaymentAmount: json['totalPaymentAmount'] as num?,
      totalReceiptAmount: json['totalReceiptAmount'] as num?,
      rows: (json['rows'] as List<dynamic>?)
          ?.map((e) => VoucherHistoryRow.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class VoucherHistoryRow {
  final int? slNo;
  final String? voucherType;
  final int? voucherId;
  final String? voucherNo;
  final String? voucherDate;
  final String? paymentMethod;
  final String? branchName;
  final num? totalAmount;
  final String? remarks;
  final List<VoucherHistoryEntry>? entries;

  VoucherHistoryRow({
    this.slNo,
    this.voucherType,
    this.voucherId,
    this.voucherNo,
    this.voucherDate,
    this.paymentMethod,
    this.branchName,
    this.totalAmount,
    this.remarks,
    this.entries,
  });

  factory VoucherHistoryRow.fromJson(Map<String, dynamic> json) {
    return VoucherHistoryRow(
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
          ?.map((e) => VoucherHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class VoucherHistoryEntry {
  final String? ledgerName;
  final String? narration;
  final num? amount;

  VoucherHistoryEntry({
    this.ledgerName,
    this.narration,
    this.amount,
  });

  factory VoucherHistoryEntry.fromJson(Map<String, dynamic> json) {
    return VoucherHistoryEntry(
      ledgerName: json['ledgerName']?.toString(),
      narration: json['narration']?.toString(),
      amount: json['amount'] as num?,
    );
  }
}
