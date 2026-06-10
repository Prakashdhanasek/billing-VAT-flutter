// To parse this JSON data, do
//
//     final getBranchPaymentSettings = getBranchPaymentSettingsFromJson(jsonString);

import 'dart:convert';

List<GetBranchPaymentSettings> getBranchPaymentSettingsFromJson(String str) => List<GetBranchPaymentSettings>.from(json.decode(str).map((x) => GetBranchPaymentSettings.fromJson(x)));

String getBranchPaymentSettingsToJson(List<GetBranchPaymentSettings> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetBranchPaymentSettings {
    int? branchId;
    String? branchName;
    String? selectedPosTerminal;
    String? selectedUpi;
    List<PosTerminal>? posTerminals;
    List<UpiAccount>? upiAccounts;

    GetBranchPaymentSettings({
        this.branchId,
        this.branchName,
        this.selectedPosTerminal,
        this.selectedUpi,
        this.posTerminals,
        this.upiAccounts,
    });

    factory GetBranchPaymentSettings.fromJson(Map<String, dynamic> json) => GetBranchPaymentSettings(
        branchId: json["branchId"],
        branchName: json["branchName"],
        selectedPosTerminal: json["selectedPosTerminal"],
        selectedUpi: json["selectedUPI"],
        posTerminals: json["posTerminals"] == null ? [] : List<PosTerminal>.from(json["posTerminals"]!.map((x) => PosTerminal.fromJson(x))),
        upiAccounts: json["upiAccounts"] == null ? [] : List<UpiAccount>.from(json["upiAccounts"]!.map((x) => UpiAccount.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "branchId": branchId,
        "branchName": branchName,
        "selectedPosTerminal": selectedPosTerminal,
        "selectedUPI": selectedUpi,
        "posTerminals": posTerminals == null ? [] : List<dynamic>.from(posTerminals!.map((x) => x.toJson())),
        "upiAccounts": upiAccounts == null ? [] : List<dynamic>.from(upiAccounts!.map((x) => x.toJson())),
    };
}

class PosTerminal {
    int? id;
    String? terminalName;
    bool? isDefault;

    PosTerminal({
        this.id,
        this.terminalName,
        this.isDefault,
    });

    factory PosTerminal.fromJson(Map<String, dynamic> json) => PosTerminal(
        id: json["id"],
        terminalName: json["terminalName"],
        isDefault: json["isDefault"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "terminalName": terminalName,
        "isDefault": isDefault,
    };
}

class UpiAccount {
    int? id;
    String? upiId;
    String? accountName;
    bool? isDefault;

    UpiAccount({
        this.id,
        this.upiId,
        this.accountName,
        this.isDefault,
    });

    factory UpiAccount.fromJson(Map<String, dynamic> json) => UpiAccount(
        id: json["id"],
        upiId: json["upiId"],
        accountName: json["accountName"],
        isDefault: json["isDefault"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "upiId": upiId,
        "accountName": accountName,
        "isDefault": isDefault,
    };
}
