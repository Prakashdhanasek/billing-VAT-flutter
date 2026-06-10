class BuyerRegisterRequestModel {
  String? fullName;
  String? mobileNumber;
  String? email;
  String? password;
  String? otp;
  String? location;

  BuyerRegisterRequestModel({
    this.fullName,
    this.mobileNumber,
    this.email,
    this.password,
    this.otp,
    this.location,
  });

  BuyerRegisterRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["fullName"] is String) {
      fullName = json["fullName"];
    }
    if (json["mobileNumber"] is String) {
      mobileNumber = json["mobileNumber"];
    }
    if (json["email"] is String) {
      email = json["email"];
    }
    if (json["password"] is String) {
      password = json["password"];
    }
    if (json["otp"] is String) {
      otp = json["otp"];
    }
    if (json["location"] is String) {
      location = json["location"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["fullName"] = fullName;
    data["mobileNumber"] = mobileNumber;
    data["email"] = email;
    data["password"] = password;
    data["otp"] = otp;
    data["location"] = location;
    return data;
  }
}
