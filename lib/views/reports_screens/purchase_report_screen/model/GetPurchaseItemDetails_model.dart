// To parse this JSON data, do
//
//     final getPurchaseItemDetails = getPurchaseItemDetailsFromJson(jsonString);

import 'dart:convert';

GetPurchaseItemDetails getPurchaseItemDetailsFromJson(String str) => GetPurchaseItemDetails.fromJson(json.decode(str));

String getPurchaseItemDetailsToJson(GetPurchaseItemDetails data) => json.encode(data.toJson());

class GetPurchaseItemDetails {
    List<Item>? items;
    Summary? summary;

    GetPurchaseItemDetails({
        this.items,
        this.summary,
    });

    factory GetPurchaseItemDetails.fromJson(Map<String, dynamic> json) => GetPurchaseItemDetails(
        items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
        summary: json["summary"] == null ? null : Summary.fromJson(json["summary"]),
    );

    Map<String, dynamic> toJson() => {
        "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
        "summary": summary?.toJson(),
    };
}

class Item {
    DateTime? invDate;
    String? invNo;
    String? vendorCode;
    String? vendorName;
    String? itemCode;
    String? itemName;
    int? variantId;
    String? variantName;
    num? price;
    num? quantity;
    double? totalAmount;

    Item({
        this.invDate,
        this.invNo,
        this.vendorCode,
        this.vendorName,
        this.itemCode,
        this.itemName,
        this.variantId,
        this.variantName,
        this.price,
        this.quantity,
        this.totalAmount,
    });

    factory Item.fromJson(Map<String, dynamic> json) => Item(
        invDate: json["invDate"] == null ? null : DateTime.parse(json["invDate"]),
        invNo: json["invNo"],
        vendorCode: json["vendorCode"],
        vendorName: json["vendorName"],
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        variantId: json["variantId"],
        variantName: json["variantName"],
        price: json["price"],
        quantity: json["quantity"],
        totalAmount: json["totalAmount"]?.toDouble(),
    );

    Map<String, dynamic> toJson() => {
        "invDate": invDate?.toIso8601String(),
        "invNo": invNo,
        "vendorCode": vendorCode,
        "vendorName": vendorName,
        "itemCode": itemCode,
        "itemName": itemName,
        "variantId": variantId,
        "variantName": variantName,
        "price": price,
        "quantity": quantity,
        "totalAmount": totalAmount,
    };
}

class Summary {
    num? totalQuantity;
    double? totalAmount;
    num? totalRecords;

    Summary({
        this.totalQuantity,
        this.totalAmount,
        this.totalRecords,
    });

    factory Summary.fromJson(Map<String, dynamic> json) => Summary(
        totalQuantity: json["totalQuantity"],
        totalAmount: json["totalAmount"]?.toDouble(),
        totalRecords: json["totalRecords"],
    );

    Map<String, dynamic> toJson() => {
        "totalQuantity": totalQuantity,
        "totalAmount": totalAmount,
        "totalRecords": totalRecords,
    };
}
