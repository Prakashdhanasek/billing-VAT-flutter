// To parse this JSON data, do
//
//     final getPersonalDetails = getPersonalDetailsFromJson(jsonString);

import 'dart:convert';

GetPersonalDetails getPersonalDetailsFromJson(String str) => GetPersonalDetails.fromJson(json.decode(str));

String getPersonalDetailsToJson(GetPersonalDetails data) => json.encode(data.toJson());

class GetPersonalDetails {
    String? id;
    String? fullName;
    String? email;
    String? phone;
    String? role;
    int? storeId;
    String? storeName;
    dynamic branchId;
    List<Branch>? branches;
    List<String>? modules;
    DateTime? createdAt;

    GetPersonalDetails({
        this.id,
        this.fullName,
        this.email,
        this.phone,
        this.role,
        this.storeId,
        this.storeName,
        this.branchId,
        this.branches,
        this.modules,
        this.createdAt,
    });

    factory GetPersonalDetails.fromJson(Map<String, dynamic> json) => GetPersonalDetails(
        id: json["id"],
        fullName: json["fullName"],
        email: json["email"],
        phone: json["phone"],
        role: json["role"],
        storeId: json["storeId"],
        storeName: json["storeName"],
        branchId: json["branchId"],
        branches: json["branches"] == null ? [] : List<Branch>.from(json["branches"]!.map((x) => Branch.fromJson(x))),
        modules: json["modules"] == null ? [] : List<String>.from(json["modules"]!.map((x) => x)),
        createdAt: json["createdAt"] == null ? null : DateTime.parse(json["createdAt"]),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "fullName": fullName,
        "email": email,
        "phone": phone,
        "role": role,
        "storeId": storeId,
        "storeName": storeName,
        "branchId": branchId,
        "branches": branches == null ? [] : List<dynamic>.from(branches!.map((x) => x.toJson())),
        "modules": modules == null ? [] : List<dynamic>.from(modules!.map((x) => x)),
        "createdAt": createdAt?.toIso8601String(),
    };
}

class Branch {
    int? id;
    String? name;

    Branch({
        this.id,
        this.name,
    });

    factory Branch.fromJson(Map<String, dynamic> json) => Branch(
        id: json["id"],
        name: json["name"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
    };
}
