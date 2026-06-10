// To parse this JSON data, do
//
//     final getAllVendor = getAllVendorFromJson(jsonString);

import 'dart:convert';

List<GetAllVendor> getAllVendorFromJson(String str) => List<GetAllVendor>.from(json.decode(str).map((x) => GetAllVendor.fromJson(x)));

String getAllVendorToJson(List<GetAllVendor> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllVendor {
    int? id;
    String? vendorCode;
    String? vendorName;
    String? contactPerson;
    String? mobileNumber;
    String? email;
    String? gstNumber;
    String? address;
    num? openingBalance;
    num? currentBalance;
    num? creditLimit;
    String? bankName;
    String? accountNumber;
    String? ifscCode;
    String? vendorType;

    GetAllVendor({
        this.id,
        this.vendorCode,
        this.vendorName,
        this.contactPerson,
        this.mobileNumber,
        this.email,
        this.gstNumber,
        this.address,
        this.openingBalance,
        this.currentBalance,
        this.creditLimit,
        this.bankName,
        this.accountNumber,
        this.ifscCode,
        this.vendorType,
    });

    factory GetAllVendor.fromJson(Map<String, dynamic> json) => GetAllVendor(
        id: json["id"],
        vendorCode: json["vendorCode"],
        vendorName: json["vendorName"],
        contactPerson: json["contactPerson"],
        mobileNumber: json["mobileNumber"],
        email: json["email"],
        gstNumber: json["gstNumber"],
        address: json["address"],
        openingBalance: json["openingBalance"],
        currentBalance: json["currentBalance"],
        creditLimit: json["creditLimit"],
        bankName: json["bankName"],
        accountNumber: json["accountNumber"],
        ifscCode: json["ifscCode"],
        vendorType: json["vendorType"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "vendorCode": vendorCode,
        "vendorName": vendorName,
        "contactPerson": contactPerson,
        "mobileNumber": mobileNumber,
        "email": email,
        "gstNumber": gstNumber,
        "address": address,
        "openingBalance": openingBalance,
        "currentBalance": currentBalance,
        "creditLimit": creditLimit,
        "bankName": bankName,
        "accountNumber": accountNumber,
        "ifscCode": ifscCode,
        "vendorType": vendorType,
    };
}
