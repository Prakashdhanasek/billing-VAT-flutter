class AdminOnlineOrder {
  final int id;
  final String orderNumber;
  final String? buyerUserId;
  final String buyerName;
  final String buyerPhone;
  final String status;
  final String paymentMethod;
  final double totalAmount;
  final int itemCount;
  final DateTime placedAt;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? deliveryAddress;

  const AdminOnlineOrder({
    required this.id,
    required this.orderNumber,
    this.buyerUserId,
    required this.buyerName,
    required this.buyerPhone,
    required this.status,
    required this.paymentMethod,
    required this.totalAmount,
    required this.itemCount,
    required this.placedAt,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.deliveryAddress,
  });

  factory AdminOnlineOrder.fromJson(Map<String, dynamic> json) {
    return AdminOnlineOrder(
      id: json['id'] as int,
      orderNumber: json['orderNumber'] as String? ?? '',
      buyerUserId: json['buyerUserId'] as String?,
      buyerName: json['buyerName'] as String? ?? '',
      buyerPhone: json['buyerPhone'] as String? ?? '',
      status: json['status'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      itemCount: json['itemCount'] as int? ?? 0,
      placedAt: DateTime.tryParse(json['placedAt'] as String? ?? '') ??
          DateTime.now(),
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      deliveryAddress: json['deliveryAddress'] as String?,
    );
  }
}
