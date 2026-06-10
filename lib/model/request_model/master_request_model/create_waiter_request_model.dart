class CreateWaiterRequestModel {
  String? fullName;
  String? email;
  String? password;
  String? phone;
  int? branchId;

  CreateWaiterRequestModel({
    this.fullName,
    this.email,
    this.password,
    this.phone,
    this.branchId,
  });

  CreateWaiterRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["fullName"] is String) {
      fullName = json["fullName"];
    }
    if (json["email"] is String) {
      email = json["email"];
    }
    if (json["password"] is String) {
      password = json["password"];
    }
    if (json["phone"] is String) {
      phone = json["phone"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["fullName"] = fullName;
    data["email"] = email;
    data["password"] = password;
    data["phone"] = phone;
    data["branchId"] = branchId;
    return data;
  }
}
