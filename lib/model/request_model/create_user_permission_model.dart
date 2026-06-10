
class CreateUserPermissionRequestModel {
  int? branchId;
  List<Permissions>? permissions;

  CreateUserPermissionRequestModel({this.branchId, this.permissions});

  CreateUserPermissionRequestModel.fromJson(Map<String, dynamic> json) {
    if(json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if(json["permissions"] is List) {
      permissions = json["permissions"] == null ? null : (json["permissions"] as List).map((e) => Permissions.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["branchId"] = branchId;
    if(permissions != null) {
      _data["permissions"] = permissions?.map((e) => e.toJson()).toList();
    }
    return _data;
  }
}

class Permissions {
  int? permissionId;
  bool? isGranted;

  Permissions({this.permissionId, this.isGranted});

  Permissions.fromJson(Map<String, dynamic> json) {
    if(json["permissionId"] is num) {
      permissionId = (json["permissionId"] as num).toInt();
    }
    if(json["isGranted"] is bool) {
      isGranted = json["isGranted"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["permissionId"] = permissionId;
    _data["isGranted"] = isGranted;
    return _data;
  }
}