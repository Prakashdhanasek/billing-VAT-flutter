
class CreateStaffOrManagerRequestModel {
  String? fullName;
  String? phone;
  String? email;
  String? password;
  String? confirmPassword;
  String? role;
  int? branchId;

  CreateStaffOrManagerRequestModel({this.fullName, this.phone, this.email, this.password, this.confirmPassword, this.role, this.branchId});

  CreateStaffOrManagerRequestModel.fromJson(Map<String, dynamic> json) {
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
    if(json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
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
    _data["branchId"] = branchId;
    return _data;
  }
}