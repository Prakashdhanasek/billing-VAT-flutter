class AddCustomersRequestModel {
  String? name;
  String? mobileNumber;
  String? email;
  String? location;
  num? creditLimit;
  num? openingBalance;
  String? gstin;
  int? branchId;
  int? areaId;

  AddCustomersRequestModel({
    this.name,
    this.mobileNumber,
    this.email,
    this.location,
    this.creditLimit,
    this.openingBalance,
    this.gstin,
    this.branchId,
    this.areaId,
  });

  AddCustomersRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["name"] is String) {
      name = json["name"];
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
    if (json["creditLimit"] is num) {
      creditLimit = json["creditLimit"];
    }
    if (json["openingBalance"] is num) {
      openingBalance = json["openingBalance"];
    }
    if (json["gstin"] is String) {
      gstin = json["gstin"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["name"] = name;
    _data["mobileNumber"] = mobileNumber;
    _data["email"] = email;
    _data["location"] = location;
    _data["creditLimit"] = creditLimit;
    _data["openingBalance"] = openingBalance;
    _data["gstin"] = gstin;
    _data["branchId"] = branchId;
    return _data;
  }
}
