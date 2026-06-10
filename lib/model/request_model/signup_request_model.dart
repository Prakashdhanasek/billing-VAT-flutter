
class SignUpRequestModel {
  String? fullName;
  String? phone;
  String? email;
  String? role;
  String? state;
  String? referralCode;

  SignUpRequestModel({this.fullName, this.phone, this.email, this.role, this.state, this.referralCode});

  SignUpRequestModel.fromJson(Map<String, dynamic> json) {
    if(json["fullName"] is String) {
      fullName = json["fullName"];
    }
    if(json["phone"] is String) {
      phone = json["phone"];
    }
    if(json["email"] is String) {
      email = json["email"];
    }
    if(json["role"] is String) {
      role = json["role"];
    }
    if(json["state"] is String) {
      state = json["state"];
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
    _data["role"] = role;
    _data["state"] = state ?? '';
    if (referralCode != null && referralCode!.isNotEmpty) {
      _data["referralCode"] = referralCode;
    }
    return _data;
  }
}