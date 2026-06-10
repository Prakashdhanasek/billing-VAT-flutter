class GetCustomersResponsetModel {
  int? id;
  String? name;
  String? customersId;
  String? mobileNumber;
  String? email;
  String? location;
  num? outstandingBalance;
  num? availableCredit;
  num? totalPurchases;
  num? creditLimit;
  num? openingBalance;
  int? branchId;
  String? branchName;
  String? gstin;
  int? areaId;
  String? areaName;

  GetCustomersResponsetModel({
    this.id,
    this.name,
    this.customersId,
    this.mobileNumber,
    this.email,
    this.location,
    this.outstandingBalance,
    this.availableCredit,
    this.totalPurchases,
    this.creditLimit,
    this.openingBalance,
    this.branchId,
    this.branchName,
    this.gstin,
    this.areaId,
    this.areaName,
  });

  GetCustomersResponsetModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["name"] is String) {
      name = json["name"];
    }
    if (json["customersId"] is String) {
      customersId = json["customersId"];
    }
    if (json["mobileNumber"] is String) {
      mobileNumber = json["mobileNumber"];
    }
    if (json["email"] is String) {
      email = json["email"];
    }
    if (json["location"] is String) {
      location = json["location"];
    }
    if (json["outstandingBalance"] is num) {
      outstandingBalance = json["outstandingBalance"];
    }
    if (json["availableCredit"] is num) {
      availableCredit = json["availableCredit"];
    }
    if (json["totalPurchases"] is num) {
      totalPurchases = json["totalPurchases"];
    }
    if (json["creditLimit"] is num) {
      creditLimit = json["creditLimit"];
    }
    if (json["openingBalance"] is num) {
      openingBalance = json["openingBalance"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if (json["gstin"] is String) {
      gstin = json["gstin"];
    }
    if (json["areaId"] is num) {
      areaId = (json["areaId"] as num).toInt();
    }
    if (json["areaName"] is String) {
      areaName = json["areaName"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["name"] = name;
    _data["customersId"] = customersId;
    _data["mobileNumber"] = mobileNumber;
    _data["email"] = email;
    _data["location"] = location;
    _data["outstandingBalance"] = outstandingBalance;
    _data["availableCredit"] = availableCredit;
    _data["totalPurchases"] = totalPurchases;
    _data["creditLimit"] = creditLimit;
    _data["openingBalance"] = openingBalance;
    _data["branchId"] = branchId;
    _data["branchName"] = branchName;
    _data["gstin"] = gstin;
    _data["areaId"] = areaId;
    _data["areaName"] = areaName;
    return _data;
  }
}
