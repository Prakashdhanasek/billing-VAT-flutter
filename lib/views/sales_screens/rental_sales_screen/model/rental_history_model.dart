class RentalHistoryItem {
  final int? id;
  final String? referenceNo;
  final String? customerName;
  final int? customerId;
  final int? branchId;
  final String? billDate;
  final String? returnDate;
  final double? advancePaymentAmount;
  final double? total;
  final String? status;
  final String? invoice;

  RentalHistoryItem({
    this.id,
    this.referenceNo,
    this.customerName,
    this.customerId,
    this.branchId,
    this.billDate,
    this.returnDate,
    this.advancePaymentAmount,
    this.total,
    this.status,
    this.invoice,
  });

  factory RentalHistoryItem.fromJson(Map<String, dynamic> json) {
    return RentalHistoryItem(
      id: json['id'] as int?,
      referenceNo: json['referenceNo'] as String?,
      customerName: json['customerName'] as String?,
      customerId: json['customerId'] as int?,
      branchId: json['branchId'] as int?,
      billDate: json['billDate'] as String?,
      returnDate: json['returnDate'] as String?,
      advancePaymentAmount: (json['advancePaymentAmount'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble(),
      status: json['status'] as String?,
      invoice: json['invoice'] as String?,
    );
  }

  static List<RentalHistoryItem> fromJsonList(List<dynamic> jsonList) {
    return jsonList
        .map((e) => RentalHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
