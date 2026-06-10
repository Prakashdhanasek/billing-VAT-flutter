// To parse this JSON data, do
//
//     final getAllCategory = getAllCategoryFromJson(jsonString);

import 'dart:convert';

List<GetAllCategory> getAllCategoryFromJson(String str) => List<GetAllCategory>.from(json.decode(str).map((x) => GetAllCategory.fromJson(x)));

String getAllCategoryToJson(List<GetAllCategory> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllCategory {
    int? id;
    String? categoryCode;
    String? categoryName;
    List<Item>? items;

    GetAllCategory({
        this.id,
        this.categoryCode,
        this.categoryName,
        this.items,
    });

    factory GetAllCategory.fromJson(Map<String, dynamic> json) => GetAllCategory(
        id: json["id"],
        categoryCode: json["categoryCode"],
        categoryName: json["categoryName"],
        items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "categoryCode": categoryCode,
        "categoryName": categoryName,
        "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
    };
}

class Item {
    int? id;
    String? itemCode;
    String? barcode;
    String? itemName;
    num? stock;
    num? salesRate;
    num? purchaseRate;
    num? tax;
    String? imageUrl;

    Item({
        this.id,
        this.itemCode,
        this.barcode,
        this.itemName,
        this.stock,
        this.salesRate,
        this.purchaseRate,
        this.tax,
        this.imageUrl,
    });

    factory Item.fromJson(Map<String, dynamic> json) => Item(
        id: json["id"],
        itemCode: json["itemCode"],
        barcode: json["barcode"],
        itemName: json["itemName"],
        stock: json["stock"],
        salesRate: json["salesRate"],
        purchaseRate: json["purchaseRate"],
        tax: json["tax"],
        imageUrl: json["imageUrl"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "itemCode": itemCode,
        "barcode": barcode,
        "itemName": itemName,
        "stock": stock,
        "salesRate": salesRate,
        "purchaseRate": purchaseRate,
        "tax": tax,
        "imageUrl": imageUrl,
    };
}
