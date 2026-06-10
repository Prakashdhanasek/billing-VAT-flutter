// To parse this JSON data, do
//
//     final getAllStaff = getAllStaffFromJson(jsonString);

import 'dart:convert';

List<GetAllStaff> getAllStaffFromJson(String str) => List<GetAllStaff>.from(json.decode(str).map((x) => GetAllStaff.fromJson(x)));

String getAllStaffToJson(List<GetAllStaff> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllStaff {
    String? id;
    String? fullName;
    String? email;
    String? phone;
    String? role;
    int? branchId;
    String? branchName;
    DateTime? createdAt;

    GetAllStaff({
        this.id,
        this.fullName,
        this.email,
        this.phone,
        this.role,
        this.branchId,
        this.branchName,
        this.createdAt,
    });

    factory GetAllStaff.fromJson(Map<String, dynamic> json) => GetAllStaff(
        id: json["id"],
        fullName: json["fullName"],
        email: json["email"],
        phone: json["phone"],
        role: json["role"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        createdAt: json["createdAt"] == null ? null : DateTime.parse(json["createdAt"]),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "fullName": fullName,
        "email": email,
        "phone": phone,
        "role": role,
        "branchId": branchId,
        "branchName": branchName,
        "createdAt": createdAt?.toIso8601String(),
    };
}
