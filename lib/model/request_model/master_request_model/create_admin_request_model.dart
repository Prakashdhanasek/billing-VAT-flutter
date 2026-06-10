
class CreateAdminRequestModel {
  String? fullName;
  String? phone;
  String? email;
  String? password;
  String? confirmPassword;
  String? role;
  String? referralCode;

  CreateAdminRequestModel({this.fullName, this.phone, this.email, this.password, this.confirmPassword, this.role, this.referralCode});

  CreateAdminRequestModel.fromJson(Map<String, dynamic> json) {
    if(json["fullName"] is String) {
      fullName = json["fullName"];
    }
    if(json["phone"] is String) {
      phone = json["phone"];
    }
    if(json["email"] is String) {
      email = json["email"];
    }
    if(json["password"] is String) {
      password = json["password"];
    }
    if(json["confirmPassword"] is String) {
      confirmPassword = json["confirmPassword"];
    }
    if(json["role"] is String) {
      role = json["role"];
    }
    if(json["referralCode"] is String) {
      referralCode = json["referralCode"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["fullName"] = fullName;
    _data["phone"] = phone;
    _data["email"] = email;
    _data["password"] = password;
    _data["confirmPassword"] = confirmPassword;
    _data["role"] = role;
    if (referralCode != null && referralCode!.isNotEmpty) {
      _data["referralCode"] = referralCode;
    }
    return _data;
  }
}