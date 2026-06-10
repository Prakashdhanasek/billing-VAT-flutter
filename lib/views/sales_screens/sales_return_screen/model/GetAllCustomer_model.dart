// To parse this JSON data, do
//
//     final getAllCustomer = getAllCustomerFromJson(jsonString);

import 'dart:convert';

List<GetAllCustomer> getAllCustomerFromJson(String str) => List<GetAllCustomer>.from(json.decode(str).map((x) => GetAllCustomer.fromJson(x)));

String getAllCustomerToJson(List<GetAllCustomer> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllCustomer {
    int? id;
    String? name;
    String? customersId;
    String? mobileNumber;
    String? email;
    String? location;
    num? balance;
    num? totalPurchases;

    GetAllCustomer({
        this.id,
        this.name,
        this.customersId,
        this.mobileNumber,
        this.email,
        this.location,
        this.balance,
        this.totalPurchases,
    });

    factory GetAllCustomer.fromJson(Map<String, dynamic> json) => GetAllCustomer(
        id: json["id"],
        name: json["name"],
        customersId: json["customersId"],
        mobileNumber: json["mobileNumber"],
        email: json["email"],
        location: json["location"],
        balance: json["balance"],
        totalPurchases: json["totalPurchases"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "customersId": customersId,
        "mobileNumber": mobileNumber,
        "email": email,
        "location": location,
        "balance": balance,
        "totalPurchases": totalPurchases,
    };
}
