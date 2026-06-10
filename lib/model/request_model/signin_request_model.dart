
class SignInRequestModel {
  String? phoneNumber;
  String? password;

  SignInRequestModel({this.phoneNumber, this.password});

  SignInRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["phoneNumber"] is String) {
      phoneNumber = json["phoneNumber"];
    }
    if (json["password"] is String) {
      password = json["password"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["phoneNumber"] = phoneNumber;
    _data["password"] = password;
    return _data;
  }
}