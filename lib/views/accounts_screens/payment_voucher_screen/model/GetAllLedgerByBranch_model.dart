// To parse this JSON data, do
//
//     final getAllLedgerByBranch = getAllLedgerByBranchFromJson(jsonString);

import 'dart:convert';

List<GetAllLedgerByBranch> getAllLedgerByBranchFromJson(String str) => List<GetAllLedgerByBranch>.from(json.decode(str).map((x) => GetAllLedgerByBranch.fromJson(x)));

String getAllLedgerByBranchToJson(List<GetAllLedgerByBranch> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllLedgerByBranch {
    int? id;
    String? ledgerCode;
    String? title;
    int? accountGroupId;
    String? accountGroupName;
    int? storeId;
    String? storeName;
    int? branchId;
    String? branchName;

    GetAllLedgerByBranch({
        this.id,
        this.ledgerCode,
        this.title,
        this.accountGroupId,
        this.accountGroupName,
        this.storeId,
        this.storeName,
        this.branchId,
        this.branchName,
    });

    factory GetAllLedgerByBranch.fromJson(Map<String, dynamic> json) => GetAllLedgerByBranch(
        id: json["id"],
        ledgerCode: json["ledgerCode"],
        title: json["title"],
        accountGroupId: json["accountGroupId"],
        accountGroupName: json["accountGroupName"],
        storeId: json["storeId"],
        storeName: json["storeName"],
        branchId: json["branchId"],
        branchName: json["branchName"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "ledgerCode": ledgerCode,
        "title": title,
        "accountGroupId": accountGroupId,
        "accountGroupName": accountGroupName,
        "storeId": storeId,
        "storeName": storeName,
        "branchId": branchId,
        "branchName": branchName,
    };
}
