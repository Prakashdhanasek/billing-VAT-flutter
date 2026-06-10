// To parse this JSON data, do
//
//     final getPurchaseManufactorDetails = getPurchaseManufactorDetailsFromJson(jsonString);

import 'dart:convert';

GetPurchaseManufactorDetails getPurchaseManufactorDetailsFromJson(String str) => GetPurchaseManufactorDetails.fromJson(json.decode(str));

String getPurchaseManufactorDetailsToJson(GetPurchaseManufactorDetails data) => json.encode(data.toJson());

class GetPurchaseManufactorDetails {
    List<Item>? items;
    Summary? summary;

    GetPurchaseManufactorDetails({
        this.items,
        this.summary,
    });

    factory GetPurchaseManufactorDetails.fromJson(Map<String, dynamic> json) => GetPurchaseManufactorDetails(
        items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
        summary: json["summary"] == null ? null : Summary.fromJson(json["summary"]),
    );

    Map<String, dynamic> toJson() => {
        "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
        "summary": summary?.toJson(),
    };
}

class Item {
    String? itemCode;
    String? itemName;
    int? variantId;
    String? variantName;
    String? category;
    String? manufacturer;
    double? price;
    num? quantity;
    double? totalAmount;

    Item({
        this.itemCode,
        this.itemName,
        this.variantId,
        this.variantName,
        this.category,
        this.manufacturer,
        this.price,
        this.quantity,
        this.totalAmount,
    });

    factory Item.fromJson(Map<String, dynamic> json) => Item(
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        variantId: json["variantId"],
        variantName: json["variantName"],
        category: json["category"],
        manufacturer: json["manufacturer"],
        price: json["price"]?.toDouble(),
        quantity: json["quantity"],
        totalAmount: json["totalAmount"]?.toDouble(),
    );

    Map<String, dynamic> toJson() => {
        "itemCode": itemCode,
        "itemName": itemName,
        "variantId": variantId,
        "variantName": variantName,
        "category": category,
        "manufacturer": manufacturer,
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
