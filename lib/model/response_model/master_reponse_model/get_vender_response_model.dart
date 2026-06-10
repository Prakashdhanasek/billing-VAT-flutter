class GetVenderResponseModel {
  int? id;
  String? vendorCode;
  String? vendorName;
  String? contactPerson;
  String? mobileNumber;
  String? email;
  String? gstNumber;
  String? address;
  int? openingBalance;
  int? currentBalance;
  int? creditLimit;
  String? bankName;
  String? accountNumber;
  String? ifscCode;
  String? vendorType;

  GetVenderResponseModel({
    this.id,
    this.vendorCode,
    this.vendorName,
    this.contactPerson,
    this.mobileNumber,
    this.email,
    this.gstNumber,
    this.address,
    this.openingBalance,
    this.currentBalance,
    this.creditLimit,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.vendorType,
  });

  GetVenderResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["vendorCode"] is String) {
      vendorCode = json["vendorCode"];
    }
    if (json["vendorName"] is String) {
      vendorName = json["vendorName"];
    }
    if (json["contactPerson"] is String) {
      contactPerson = json["contactPerson"];
    }
    if (json["mobileNumber"] is String) {
      mobileNumber = json["mobileNumber"];
    }
    if (json["email"] is String) {
      email = json["email"];
    }
    if (json["gstNumber"] is String) {
      gstNumber = json["gstNumber"];
    }
    if (json["address"] is String) {
      address = json["address"];
    }
    if (json["openingBalance"] is num) {
      openingBalance = (json["openingBalance"] as num).toInt();
    }
    if (json["currentBalance"] is num) {
      currentBalance = (json["currentBalance"] as num).toInt();
    }
    if (json["creditLimit"] is num) {
      creditLimit = (json["creditLimit"] as num).toInt();
    }
    if (json["bankName"] is String) {
      bankName = json["bankName"];
    }
    if (json["accountNumber"] is String) {
      accountNumber = json["accountNumber"];
    }
    if (json["ifscCode"] is String) {
      ifscCode = json["ifscCode"];
    }
    if (json["vendorType"] is String) {
      vendorType = json["vendorType"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["vendorCode"] = vendorCode;
    _data["vendorName"] = vendorName;
    _data["contactPerson"] = contactPerson;
    _data["mobileNumber"] = mobileNumber;
    _data["email"] = email;
    _data["gstNumber"] = gstNumber;
    _data["address"] = address;
    _data["openingBalance"] = openingBalance;
    _data["currentBalance"] = currentBalance;
    _data["creditLimit"] = creditLimit;
    _data["bankName"] = bankName;
    _data["accountNumber"] = accountNumber;
    _data["ifscCode"] = ifscCode;
    _data["vendorType"] = vendorType;
    return _data;
  }
}
