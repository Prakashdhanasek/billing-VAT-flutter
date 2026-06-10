class AdminOnlineOrderItem {
  final int onlineCatalogItemId;
  final int? onlineCatalogItemVariantId;
  final String itemName;
  final String? variantLabel;
  final String? unitLabel;
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  const AdminOnlineOrderItem({
    required this.onlineCatalogItemId,
    this.onlineCatalogItemVariantId,
    required this.itemName,
    this.variantLabel,
    this.unitLabel,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  factory AdminOnlineOrderItem.fromJson(Map<String, dynamic> json) {
    return AdminOnlineOrderItem(
      onlineCatalogItemId: json['onlineCatalogItemId'] as int,
      onlineCatalogItemVariantId: json['onlineCatalogItemVariantId'] as int?,
      itemName: json['itemName'] as String? ?? '',
      variantLabel: json['variantLabel'] as String?,
      unitLabel: json['unitLabel'] as String?,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: json['quantity'] as int? ?? 0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AdminOnlineOrderDetail {
  final int id;
  final String orderNumber;
  final String paymentMethod;
  final String status;
  final double subTotal;
  final double deliveryFee;
  final double handlingFee;
  final double totalAmount;
  final String receiverName;
  final String receiverPhone;
  final String? deliveryAddress;
  final String? deliveryInstructions;
  final String? deliveryNote;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? billNo;
  final DateTime placedAt;
  final List<AdminOnlineOrderItem> items;

  const AdminOnlineOrderDetail({
    required this.id,
    required this.orderNumber,
    required this.paymentMethod,
    required this.status,
    required this.subTotal,
    required this.deliveryFee,
    required this.handlingFee,
    required this.totalAmount,
    required this.receiverName,
    required this.receiverPhone,
    this.deliveryAddress,
    this.deliveryInstructions,
    this.deliveryNote,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.billNo,
    required this.placedAt,
    required this.items,
  });

  factory AdminOnlineOrderDetail.fromJson(Map<String, dynamic> json) {
    return AdminOnlineOrderDetail(
      id: json['id'] as int,
      orderNumber: json['orderNumber'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? '',
      status: json['status'] as String? ?? '',
      subTotal: (json['subTotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      handlingFee: (json['handlingFee'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      receiverName: json['receiverName'] as String? ?? '',
      receiverPhone: json['receiverPhone'] as String? ?? '',
      deliveryAddress: json['deliveryAddress'] as String?,
      deliveryInstructions: json['deliveryInstructions'] as String?,
      deliveryNote: json['deliveryNote'] as String?,
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      billNo: json['billNo'] as String?,
      placedAt: DateTime.tryParse(json['placedAt'] as String? ?? '') ??
          DateTime.now(),
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => AdminOnlineOrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
