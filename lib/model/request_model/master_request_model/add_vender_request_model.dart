class AddVenderRequestModel {
  String vendorName;
  String? contactPerson;
  String? mobileNumber;
  String? email;
  String? gstNumber;
  double? openingBalance;

  AddVenderRequestModel({
    required this.vendorName,
    this.contactPerson,
    this.mobileNumber,
    this.email,
    this.gstNumber,
    this.openingBalance,
  });

  AddVenderRequestModel.fromJson(Map<String, dynamic> json)
      : vendorName = json["vendorName"] ?? '' {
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
    if (json["openingBalance"] is num) {
      openingBalance = (json["openingBalance"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["vendorName"] = vendorName;
    if (contactPerson != null) data["contactPerson"] = contactPerson;
    if (mobileNumber != null) data["mobileNumber"] = mobileNumber;
    if (email != null) data["email"] = email;
    if (gstNumber != null) data["gstNumber"] = gstNumber;
    data["openingBalance"] = openingBalance ?? 0;
    return data;
  }
}
