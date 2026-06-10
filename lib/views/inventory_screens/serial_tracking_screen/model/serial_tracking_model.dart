class SerialTrackingResponse {
  final bool success;
  final String? message;
  final List<SerialTrackingItem> data;

  SerialTrackingResponse({
    required this.success,
    this.message,
    required this.data,
  });

  factory SerialTrackingResponse.fromJson(Map<String, dynamic> json) {
    return SerialTrackingResponse(
      success: json['success'] ?? false,
      message: json['message'],
      data: json['data'] != null
          ? List<SerialTrackingItem>.from(
              (json['data'] as List).map((x) => SerialTrackingItem.fromJson(x)))
          : [],
    );
  }
}

class SerialTrackingItem {
  final String? serialNumber;
  final String? itemName;
  final String? partyName;
  final String? orderType;
  final String? invoiceNo;
  final String? dateOfPurchase;
  final String? dateOfSale;
  final String? dateOfPurchaseReturn;
  final String? dateOfSaleReturn;
  final double? amount;

  SerialTrackingItem({
    this.serialNumber,
    this.itemName,
    this.partyName,
    this.orderType,
    this.invoiceNo,
    this.dateOfPurchase,
    this.dateOfSale,
    this.dateOfPurchaseReturn,
    this.dateOfSaleReturn,
    this.amount,
  });

  factory SerialTrackingItem.fromJson(Map<String, dynamic> json) {
    return SerialTrackingItem(
      serialNumber: json['serialNumber'],
      itemName: json['itemName'],
      partyName: json['partyName'],
      orderType: json['orderType'],
      invoiceNo: json['invoiceNo'],
      dateOfPurchase: json['dateOfPurchase'],
      dateOfSale: json['dateOfSale'],
      dateOfPurchaseReturn: json['dateOfPurchaseReturn'],
      dateOfSaleReturn: json['dateOfSaleReturn'],
      amount: (json['amount'] != null)
          ? (json['amount'] as num).toDouble()
          : null,
    );
  }
}
