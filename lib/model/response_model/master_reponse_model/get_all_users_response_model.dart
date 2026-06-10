
class GetAllUsersResponseModel {
  String? id;
  String? fullName;
  String? email;
  String? phone;
  String? role;
  String? createdAt;
  int? branchId;
  String? branchName;
  bool? isActive;

  GetAllUsersResponseModel({this.id, this.fullName, this.email, this.phone, this.role, this.createdAt, this.branchId, this.branchName, this.isActive});

  GetAllUsersResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["id"] is String) {
      id = json["id"];
    }
    if(json["fullName"] is String) {
      fullName = json["fullName"];
    }
    if(json["email"] is String) {
      email = json["email"];
    }
    if(json["phone"] is String) {
      phone = json["phone"];
    }
    if(json["role"] is String) {
      role = json["role"];
    }
    if(json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
    if(json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if(json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if(json["isActive"] is bool) {
      isActive = json["isActive"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["fullName"] = fullName;
    _data["email"] = email;
    _data["phone"] = phone;
    _data["role"] = role;
    _data["createdAt"] = createdAt;
    _data["branchId"] = branchId;
    _data["branchName"] = branchName;
    _data["isActive"] = isActive;
    return _data;
  }
}