// To parse this JSON data, do
//
//     final getBranchDetails = getBranchDetailsFromJson(jsonString);

import 'dart:convert';

GetBranchDetails getBranchDetailsFromJson(String str) => GetBranchDetails.fromJson(json.decode(str));

String getBranchDetailsToJson(GetBranchDetails data) => json.encode(data.toJson());

class GetBranchDetails {
    dynamic branchId;
    List<Branch>? branches;

    GetBranchDetails({
        this.branchId,
        this.branches,
    });

    factory GetBranchDetails.fromJson(Map<String, dynamic> json) => GetBranchDetails(
        branchId: json["branchId"],
        branches: json["branches"] == null ? [] : List<Branch>.from(json["branches"]!.map((x) => Branch.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "branchId": branchId,
        "branches": branches == null ? [] : List<dynamic>.from(branches!.map((x) => x.toJson())),
    };
}

class Branch {
    int? id;
    int? storeId;
    String? branchName;
    String? branchType;
    String? status;
    String? address;
    String? city;
    String? state;
    String? pincode;
    String? regionalLanguage;
    String? invoicePrefix;
    int? invoiceLastNumber;
    String? localSalesInvoicePrefix;
    int? localSalesInvoiceLastNumber;
    int? tableCount;
    DateTime? createdAt;
    DateTime? updatedAt;

    Branch({
        this.id,
        this.storeId,
        this.branchName,
        this.branchType,
        this.status,
        this.address,
        this.city,
        this.state,
        this.pincode,
        this.regionalLanguage,
        this.invoicePrefix,
        this.invoiceLastNumber,
        this.localSalesInvoicePrefix,
        this.localSalesInvoiceLastNumber,
        this.tableCount,
        this.createdAt,
        this.updatedAt,
    });

    factory Branch.fromJson(Map<String, dynamic> json) => Branch(
        id: json["id"],
        storeId: json["storeId"],
        branchName: json["branchName"],
        branchType: json["branchType"],
        status: json["status"],
        address: json["address"],
        city: json["city"],
        state: json["state"],
        pincode: json["pincode"],
        regionalLanguage: json["regionalLanguage"],
        invoicePrefix: json["invoicePrefix"],
        invoiceLastNumber: json["invoiceLastNumber"],
        localSalesInvoicePrefix: json["localSalesInvoicePrefix"],
        localSalesInvoiceLastNumber: json["localSalesInvoiceLastNumber"],
        tableCount: json["tableCount"],
        createdAt: json["createdAt"] == null ? null : DateTime.parse(json["createdAt"]),
        updatedAt: json["updatedAt"] == null ? null : DateTime.parse(json["updatedAt"]),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "storeId": storeId,
        "branchName": branchName,
        "branchType": branchType,
        "status": status,
        "address": address,
        "city": city,
        "state": state,
        "pincode": pincode,
        "regionalLanguage": regionalLanguage,
        "invoicePrefix": invoicePrefix,
        "invoiceLastNumber": invoiceLastNumber,
        "localSalesInvoicePrefix": localSalesInvoicePrefix,
        "localSalesInvoiceLastNumber": localSalesInvoiceLastNumber,
        "tableCount": tableCount,
        "createdAt": createdAt?.toIso8601String(),
        "updatedAt": updatedAt?.toIso8601String(),
    };
}
