// To parse this JSON data, do
//
//     final getStoreDetails = getStoreDetailsFromJson(jsonString);

import 'dart:convert';

List<GetStoreDetails> getStoreDetailsFromJson(String str) => List<GetStoreDetails>.from(json.decode(str).map((x) => GetStoreDetails.fromJson(x)));

String getStoreDetailsToJson(List<GetStoreDetails> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetStoreDetails {
    int? id;
    String? adminId;
    String? storeName;
    String? businessType;
    String? phone;
    String? email;
    String? address;
    String? city;
    String? state;
    String? gstin;
    String? logo;
    DateTime? createdAt;
    DateTime? updatedAt;

    GetStoreDetails({
        this.id,
        this.adminId,
        this.storeName,
        this.businessType,
        this.phone,
        this.email,
        this.address,
        this.city,
        this.state,
        this.gstin,
        this.logo,
        this.createdAt,
        this.updatedAt,
    });

    factory GetStoreDetails.fromJson(Map<String, dynamic> json) => GetStoreDetails(
        id: json["id"],
        adminId: json["adminId"],
        storeName: json["storeName"],
        businessType: json["businessType"],
        phone: json["phone"],
        email: json["email"],
        address: json["address"],
        city: json["city"],
        state: json["state"],
        gstin: json["gstin"],
        logo: json["logo"],
        createdAt: json["createdAt"] == null ? null : DateTime.parse(json["createdAt"]),
        updatedAt: json["updatedAt"] == null ? null : DateTime.parse(json["updatedAt"]),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "adminId": adminId,
        "storeName": storeName,
        "businessType": businessType,
        "phone": phone,
        "email": email,
        "address": address,
        "city": city,
        "state": state,
        "gstin": gstin,
        "logo": logo,
        "createdAt": createdAt?.toIso8601String(),
        "updatedAt": updatedAt?.toIso8601String(),
    };
}
