// To parse this JSON data, do
//
//     final getAllLedgerByFilter = getAllLedgerByFilterFromJson(jsonString);

import 'dart:convert';

List<GetAllLedgerByFilter> getAllLedgerByFilterFromJson(String str) => List<GetAllLedgerByFilter>.from(json.decode(str).map((x) => GetAllLedgerByFilter.fromJson(x)));

String getAllLedgerByFilterToJson(List<GetAllLedgerByFilter> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllLedgerByFilter {
    int? id;
    String? ledgerCode;
    String? title;
    int? accountGroupId;
    String? accountGroupName;
    int? storeId;
    String? storeName;
    int? branchId;
    String? branchName;
    num? balanceAmount;
    num? excessAmount;

    GetAllLedgerByFilter({
        this.id,
        this.ledgerCode,
        this.title,
        this.accountGroupId,
        this.accountGroupName,
        this.storeId,
        this.storeName,
        this.branchId,
        this.branchName,
        this.balanceAmount,
        this.excessAmount,
    });

    factory GetAllLedgerByFilter.fromJson(Map<String, dynamic> json) => GetAllLedgerByFilter(
        id: json["id"],
        ledgerCode: json["ledgerCode"],
        title: json["title"],
        accountGroupId: json["accountGroupId"],
        accountGroupName: json["accountGroupName"],
        storeId: json["storeId"],
        storeName: json["storeName"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        balanceAmount: json["balanceAmount"],
        excessAmount: json["excessAmount"],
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
        "balanceAmount": balanceAmount,
        "excessAmount": excessAmount,
    };
}
