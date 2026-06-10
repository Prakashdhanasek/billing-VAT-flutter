
class UserPermissionResponseModel {
  String? userId;
  String? userName;
  String? userEmail;
  List<Permissions>? permissions;

  UserPermissionResponseModel({this.userId, this.userName, this.userEmail, this.permissions});

  UserPermissionResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["userId"] is String) {
      userId = json["userId"];
    }
    if(json["userName"] is String) {
      userName = json["userName"];
    }
    if(json["userEmail"] is String) {
      userEmail = json["userEmail"];
    }
    if(json["permissions"] is List) {
      permissions = json["permissions"] == null ? null : (json["permissions"] as List).map((e) => Permissions.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["userId"] = userId;
    _data["userName"] = userName;
    _data["userEmail"] = userEmail;
    if(permissions != null) {
      _data["permissions"] = permissions?.map((e) => e.toJson()).toList();
    }
    return _data;
  }
}

class Permissions {
  int? id;
  String? permissionCode;
  String? permissionName;
  String? description;
  bool? isActive;
  bool? isGranted;

  Permissions({this.id, this.permissionCode, this.permissionName, this.description, this.isActive, this.isGranted});

  Permissions.fromJson(Map<String, dynamic> json) {
    if(json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if(json["permissionCode"] is String) {
      permissionCode = json["permissionCode"];
    }
    if(json["permissionName"] is String) {
      permissionName = json["permissionName"];
    }
    if(json["description"] is String) {
      description = json["description"];
    }
    if(json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if(json["isGranted"] is bool) {
      isGranted = json["isGranted"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["permissionCode"] = permissionCode;
    _data["permissionName"] = permissionName;
    _data["description"] = description;
    _data["isActive"] = isActive;
    _data["isGranted"] = isGranted;
    return _data;
  }
}