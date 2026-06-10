class DeliveryAreaModel {
  int? id;
  int? storeId;
  int? branchId;
  int? customerAreaId;
  String? areaName;
  double? latitude;
  double? longitude;
  double? radiusKm;
  double? deliveryCharge;
  double? handlingFee;
  int? estimatedDeliveryMinutes;
  double? minimumOrderAmount;
  bool? isActive;
  List<String>? deliveryTypes;

  DeliveryAreaModel({
    this.id,
    this.storeId,
    this.branchId,
    this.customerAreaId,
    this.areaName,
    this.latitude,
    this.longitude,
    this.radiusKm,
    this.deliveryCharge,
    this.handlingFee,
    this.estimatedDeliveryMinutes,
    this.minimumOrderAmount,
    this.isActive,
    this.deliveryTypes,
  });

  DeliveryAreaModel.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    storeId = json['storeId'] is int ? json['storeId'] : null;
    branchId = json['branchId'] is int ? json['branchId'] : null;
    customerAreaId =
        json['customerAreaId'] is int ? json['customerAreaId'] : null;
    areaName = json['areaName'] is String ? json['areaName'] : null;
    latitude = json['latitude'] != null
        ? (json['latitude'] as num).toDouble()
        : null;
    longitude = json['longitude'] != null
        ? (json['longitude'] as num).toDouble()
        : null;
    radiusKm = json['radiusKm'] != null
        ? (json['radiusKm'] as num).toDouble()
        : null;
    deliveryCharge = json['deliveryCharge'] != null
        ? (json['deliveryCharge'] as num).toDouble()
        : null;
    handlingFee = json['handlingFee'] != null
      ? (json['handlingFee'] as num).toDouble()
      : null;
    estimatedDeliveryMinutes = json['estimatedDeliveryMinutes'] is int
        ? json['estimatedDeliveryMinutes']
        : null;
    minimumOrderAmount = json['minimumOrderAmount'] != null
        ? (json['minimumOrderAmount'] as num).toDouble()
        : null;
    isActive = json['isActive'] is bool ? json['isActive'] : null;
    if (json['deliveryTypes'] is List) {
      deliveryTypes = (json['deliveryTypes'] as List)
          .map((e) => e.toString())
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['areaName'] = areaName;
    if (latitude != null) data['latitude'] = latitude;
    if (longitude != null) data['longitude'] = longitude;
    if (radiusKm != null) data['radiusKm'] = radiusKm;
    data['deliveryCharge'] = deliveryCharge ?? 0;
    data['handlingFee'] = handlingFee ?? 0;
    data['estimatedDeliveryMinutes'] = estimatedDeliveryMinutes ?? 30;
    data['minimumOrderAmount'] = minimumOrderAmount ?? 0;
    data['isActive'] = isActive ?? true;
    if (customerAreaId != null) data['customerAreaId'] = customerAreaId;
    if (deliveryTypes != null) data['deliveryTypes'] = deliveryTypes;
    return data;
  }
}
