// To parse this JSON data, do
//
//     final getAllManufacture = getAllManufactureFromJson(jsonString);

import 'dart:convert';

List<GetAllManufacture> getAllManufactureFromJson(String str) => List<GetAllManufacture>.from(json.decode(str).map((x) => GetAllManufacture.fromJson(x)));

String getAllManufactureToJson(List<GetAllManufacture> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllManufacture {
    int? id;
    String? code;
    String? name;
    String? email;
    String? phone;

    GetAllManufacture({
        this.id,
        this.code,
        this.name,
        this.email,
        this.phone,
    });

    factory GetAllManufacture.fromJson(Map<String, dynamic> json) => GetAllManufacture(
        id: json["id"],
        code: json["code"],
        name: json["name"],
        email: json["email"],
        phone: json["phone"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "code": code,
        "name": name,
        "email": email,
        "phone": phone,
    };
}
