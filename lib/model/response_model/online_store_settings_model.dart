class OnlineStoreSettingsModel {
  int? id;
  int? storeId;
  int? branchId;
  bool? isOnlineStoreEnabled;
  double? minimumOrderAmount;
  bool? acceptCOD;
  bool? acceptOnlinePayment;
  String? storeOpenTime;
  String? storeCloseTime;
  int? estimatedDeliveryMinutes;
  bool? autoAcceptOrders;
  String? storeDescription;
  String? bannerImageUrl;
  String? contactPhoneNumber;

  OnlineStoreSettingsModel({
    this.id,
    this.storeId,
    this.branchId,
    this.isOnlineStoreEnabled,
    this.minimumOrderAmount,
    this.acceptCOD,
    this.acceptOnlinePayment,
    this.storeOpenTime,
    this.storeCloseTime,
    this.estimatedDeliveryMinutes,
    this.autoAcceptOrders,
    this.storeDescription,
    this.bannerImageUrl,
    this.contactPhoneNumber,
  });

  OnlineStoreSettingsModel.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    storeId = json['storeId'] is int ? json['storeId'] : null;
    branchId = json['branchId'] is int ? json['branchId'] : null;
    isOnlineStoreEnabled = json['isOnlineStoreEnabled'] is bool
        ? json['isOnlineStoreEnabled']
        : null;
    minimumOrderAmount = json['minimumOrderAmount'] != null
        ? (json['minimumOrderAmount'] as num).toDouble()
        : null;
    acceptCOD = json['acceptCOD'] is bool ? json['acceptCOD'] : null;
    acceptOnlinePayment = json['acceptOnlinePayment'] is bool
        ? json['acceptOnlinePayment']
        : null;
    storeOpenTime =
        json['storeOpenTime'] is String ? json['storeOpenTime'] : null;
    storeCloseTime =
        json['storeCloseTime'] is String ? json['storeCloseTime'] : null;
    estimatedDeliveryMinutes = json['estimatedDeliveryMinutes'] is int
        ? json['estimatedDeliveryMinutes']
        : null;
    autoAcceptOrders =
        json['autoAcceptOrders'] is bool ? json['autoAcceptOrders'] : null;
    storeDescription =
        json['storeDescription'] is String ? json['storeDescription'] : null;
    bannerImageUrl =
        json['bannerImageUrl'] is String ? json['bannerImageUrl'] : null;
    contactPhoneNumber =
        json['contactPhoneNumber'] is String ? json['contactPhoneNumber'] : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['isOnlineStoreEnabled'] = isOnlineStoreEnabled ?? false;
    data['minimumOrderAmount'] = minimumOrderAmount ?? 0;
    data['acceptCOD'] = acceptCOD ?? false;
    data['acceptOnlinePayment'] = acceptOnlinePayment ?? false;
    data['storeOpenTime'] = storeOpenTime;
    data['storeCloseTime'] = storeCloseTime;
    data['estimatedDeliveryMinutes'] = estimatedDeliveryMinutes ?? 30;
    data['autoAcceptOrders'] = autoAcceptOrders ?? false;
    data['storeDescription'] = storeDescription;
    data['bannerImageUrl'] = bannerImageUrl;
    if (contactPhoneNumber != null) {
      data['contactPhoneNumber'] = contactPhoneNumber;
    }
    return data;
  }

  OnlineStoreSettingsModel copyWith({
    String? bannerImageUrl,
    String? contactPhoneNumber,
  }) {
    return OnlineStoreSettingsModel(
      id: id,
      storeId: storeId,
      branchId: branchId,
      isOnlineStoreEnabled: isOnlineStoreEnabled,
      minimumOrderAmount: minimumOrderAmount,
      acceptCOD: acceptCOD,
      acceptOnlinePayment: acceptOnlinePayment,
      storeOpenTime: storeOpenTime,
      storeCloseTime: storeCloseTime,
      estimatedDeliveryMinutes: estimatedDeliveryMinutes,
      autoAcceptOrders: autoAcceptOrders,
      storeDescription: storeDescription,
      bannerImageUrl: bannerImageUrl ?? this.bannerImageUrl,
      contactPhoneNumber: contactPhoneNumber ?? this.contactPhoneNumber,
    );
  }
}
