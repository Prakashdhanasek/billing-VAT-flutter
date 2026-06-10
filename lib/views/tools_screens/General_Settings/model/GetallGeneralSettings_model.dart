// To parse this JSON data, do
//
//     final getallGeneralSettings = getallGeneralSettingsFromJson(jsonString);

import 'dart:convert';

List<GetallGeneralSettings> getallGeneralSettingsFromJson(String str) => List<GetallGeneralSettings>.from(json.decode(str).map((x) => GetallGeneralSettings.fromJson(x)));

String getallGeneralSettingsToJson(List<GetallGeneralSettings> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class OrderTypeSetting {
    int? id;
    String? name;
    bool? isActive;
    int? sortOrder;

    OrderTypeSetting({
        this.id,
        this.name,
        this.isActive,
        this.sortOrder,
    });

    factory OrderTypeSetting.fromJson(Map<String, dynamic> json) => OrderTypeSetting(
        id: json["id"],
        name: json["name"],
        isActive: json["isActive"],
        sortOrder: json["sortOrder"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "isActive": isActive,
        "sortOrder": sortOrder,
    };
}

class GetallGeneralSettings {
    int? branchId;
    String? branchName;
    String? regionalLanguage;
    bool? switchToRegionalLanguage;
    bool? negativeStockEntry;
    bool? showCashReceived;
    bool? showCashBalance;
    bool? receiptPreview;
    bool? printPreviewScreen;
    bool? showVariantType;
    int? kotReceiptPrintCount;
    int? cashReceiptPrintCount;
    bool? sendKotToKitchen;
    bool? sendCashReceipt;
    bool? enableTakeawayUpdate;
    int? tableOrderWaitTime;
    String? shopOpeningTime;
    String? shopClosingTime;
    bool? rentalMode;
    bool? rentalItemShowSale;
    List<OrderTypeSetting>? orderTypeSettings;

    GetallGeneralSettings({
        this.branchId,
        this.branchName,
        this.regionalLanguage,
        this.switchToRegionalLanguage,
        this.negativeStockEntry,
        this.showCashReceived,
        this.showCashBalance,
        this.receiptPreview,
        this.printPreviewScreen,
        this.showVariantType,
        this.kotReceiptPrintCount,
        this.cashReceiptPrintCount,
        this.sendKotToKitchen,
        this.sendCashReceipt,
        this.enableTakeawayUpdate,
        this.tableOrderWaitTime,
        this.shopOpeningTime,
        this.rentalMode,
        this.rentalItemShowSale,
        this.orderTypeSettings,
    });

    factory GetallGeneralSettings.fromJson(Map<String, dynamic> json) => GetallGeneralSettings(
        branchId: json["branchId"],
        branchName: json["branchName"],
        regionalLanguage: json["regionalLanguage"],
        switchToRegionalLanguage: json["switchToRegionalLanguage"],
        negativeStockEntry: json["negativeStockEntry"],
        showCashReceived: json["showCashReceived"],
        showCashBalance: json["showCashBalance"],
        receiptPreview: json["receiptPreview"],
        printPreviewScreen: json["printPreviewScreen"],
        showVariantType: json["showVariantType"],
        kotReceiptPrintCount: json["kotReceiptPrintCount"],
        cashReceiptPrintCount: json["cashReceiptPrintCount"],
        sendKotToKitchen: json["sendKotToKitchen"],
        sendCashReceipt: json["sendCashReceipt"],
        enableTakeawayUpdate: json["enableTakeawayUpdate"],
        tableOrderWaitTime: json["tableOrderWaitTime"],
        shopOpeningTime: json["shopOpeningTime"],
        rentalMode: json["rentalMode"],
        rentalItemShowSale: json["rentalItemShowSale"],
        orderTypeSettings: json["orderTypeSettings"] == null
            ? null
            : List<OrderTypeSetting>.from(
                json["orderTypeSettings"].map((x) => OrderTypeSetting.fromJson(x)),
              ),
    );

    Map<String, dynamic> toJson() => {
        "branchId": branchId,
        "branchName": branchName,
        "regionalLanguage": regionalLanguage,
        "switchToRegionalLanguage": switchToRegionalLanguage,
        "negativeStockEntry": negativeStockEntry,
        "showCashReceived": showCashReceived,
        "showCashBalance": showCashBalance,
        "receiptPreview": receiptPreview,
        "printPreviewScreen": printPreviewScreen,
        "showVariantType": showVariantType,
        "kotReceiptPrintCount": kotReceiptPrintCount,
        "cashReceiptPrintCount": cashReceiptPrintCount,
        "sendKotToKitchen": sendKotToKitchen,
        "sendCashReceipt": sendCashReceipt,
        "enableTakeawayUpdate": enableTakeawayUpdate,
        "tableOrderWaitTime": tableOrderWaitTime,
        "shopOpeningTime": shopOpeningTime,
        "rentalMode": rentalMode,
        "rentalItemShowSale": rentalItemShowSale,
        "orderTypeSettings": orderTypeSettings == null
            ? null
            : List<dynamic>.from(orderTypeSettings!.map((x) => x.toJson())),
    };
}
