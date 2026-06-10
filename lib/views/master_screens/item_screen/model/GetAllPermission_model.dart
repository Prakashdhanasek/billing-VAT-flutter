// To parse this JSON data, do
//
//     final getAllPermissions = getAllPermissionsFromJson(jsonString);

import 'dart:convert';

GetAllPermissions getAllPermissionsFromJson(String str) => GetAllPermissions.fromJson(json.decode(str));

String getAllPermissionsToJson(GetAllPermissions data) => json.encode(data.toJson());

class GetAllPermissions {
    String? userId;
    String? userName;
    String? userEmail;
    List<Permission>? permissions;

    GetAllPermissions({
        this.userId,
        this.userName,
        this.userEmail,
        this.permissions,
    });

    factory GetAllPermissions.fromJson(Map<String, dynamic> json) => GetAllPermissions(
        userId: json["userId"],
        userName: json["userName"],
        userEmail: json["userEmail"],
        permissions: json["permissions"] == null ? [] : List<Permission>.from(json["permissions"]!.map((x) => Permission.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "userId": userId,
        "userName": userName,
        "userEmail": userEmail,
        "permissions": permissions == null ? [] : List<dynamic>.from(permissions!.map((x) => x.toJson())),
    };
}

class Permission {
    int? id;
    String? permissionCode;
    String? permissionName;
    String? description;
    bool? isActive;
    bool? isGranted;

    Permission({
        this.id,
        this.permissionCode,
        this.permissionName,
        this.description,
        this.isActive,
        this.isGranted,
    });

    factory Permission.fromJson(Map<String, dynamic> json) => Permission(
        id: json["id"],
        permissionCode: json["permissionCode"],
        permissionName: json["permissionName"],
        description: json["description"],
        isActive: json["isActive"],
        isGranted: json["isGranted"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "permissionCode": permissionCode,
        "permissionName": permissionName,
        "description": description,
        "isActive": isActive,
        "isGranted": isGranted,
    };
}
