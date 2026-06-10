class RentalInvoiceItem {
  final int? id;
  final String? referenceNo;
  final String? customerName;
  final int? customerId;
  final int? branchId;
  final String? billDate;
  final String? returnDate;
  final String? returnTime;
  final double? discountAmount;
  final double? balanceDue;
  final double? excessAmount;
  final String? excessAmountVoucher;
  final double? voucherAmount;
  final double? advancePaymentAmount;
  final double? total;
  final String? status;
  final String? invoice;

  RentalInvoiceItem({
    this.id,
    this.referenceNo,
    this.customerName,
    this.customerId,
    this.branchId,
    this.billDate,
    this.returnDate,
    this.returnTime,
    this.discountAmount,
    this.balanceDue,
    this.excessAmount,
    this.excessAmountVoucher,
    this.voucherAmount,
    this.advancePaymentAmount,
    this.total,
    this.status,
    this.invoice,
  });

  factory RentalInvoiceItem.fromJson(Map<String, dynamic> json) {
    return RentalInvoiceItem(
      id: json['id'] as int?,
      referenceNo: json['referenceNo'] as String?,
      customerName: json['customerName'] as String?,
      customerId: json['customerId'] as int?,
      branchId: json['branchId'] as int?,
      billDate: json['billDate'] as String?,
      returnDate: json['returnDate'] as String?,
      returnTime: json['returnTime'] as String?,
      discountAmount: (json['discountAmount'] as num?)?.toDouble(),
      balanceDue: (json['balanceDue'] as num?)?.toDouble(),
      excessAmount: (json['excessAmount'] as num?)?.toDouble(),
      excessAmountVoucher: json['excessAmountVoucher'] as String?,
      voucherAmount: (json['voucherAmount'] as num?)?.toDouble(),
      advancePaymentAmount: (json['advancePaymentAmount'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble(),
      status: json['status'] as String?,
      invoice: json['invoice'] as String?,
    );
  }

  static List<RentalInvoiceItem> fromJsonList(List<dynamic> jsonList) {
    return jsonList
        .map((e) => RentalInvoiceItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
