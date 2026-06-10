// To parse this JSON data, do
//
//     final getAllProduct = getAllProductFromJson(jsonString);

import 'dart:convert';

import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';

List<GetAllProduct> getAllProductFromJson(String str) => List<GetAllProduct>.from(json.decode(str).map((x) => GetAllProduct.fromJson(x)));

String getAllProductToJson(List<GetAllProduct> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllProduct {
    int? id;
    String? itemCode;
    String? barcode;
    String? itemName;
    int? categoryId;
    String? categoryName;
    int? itemClass;
    String? itemClassName;
    num? purchaseRate;
    num? salesRate;
    num? mrp;
    num? stock;
    num? tax;
    String? saleGstType;
    String? purchaseGstType;
    String? hsnCode;
    String? regionalName;
    int? manufacturerId;
    String? manufacturerName;
    bool? salesInclusive;
    bool? purchaseInclusive;
    String? unit;
    num? netWeight;
    String? rack;
    num? cost;
    num? gstInPurchaseRate;
    num? gstInSalesRate;
    String? imageUrl;
    int? branchId;
    String? branchName;
    String? regionalLanguage;
    bool? switchToRegionalLanguage;
    bool? negativeStockEntry;
    int? variantType;
    String? variantTypeName;
    String? baseUnit;
    bool? hasVariants;
    List<ItemVariant>? variants;

    GetAllProduct({
        this.id,
        this.itemCode,
        this.barcode,
        this.itemName,
        this.categoryId,
        this.categoryName,
        this.itemClass,
        this.itemClassName,
        this.purchaseRate,
        this.salesRate,
        this.mrp,
        this.stock,
        this.tax,
        this.saleGstType,
        this.purchaseGstType,
        this.hsnCode,
        this.regionalName,
        this.manufacturerId,
        this.manufacturerName,
        this.salesInclusive,
        this.purchaseInclusive,
        this.unit,
        this.netWeight,
        this.rack,
        this.cost,
        this.gstInPurchaseRate,
        this.gstInSalesRate,
        this.imageUrl,
        this.branchId,
        this.branchName,
        this.regionalLanguage,
        this.switchToRegionalLanguage,
        this.negativeStockEntry,
        this.variantType,
        this.variantTypeName,
        this.baseUnit,
        this.hasVariants,
        this.variants,
    });

    factory GetAllProduct.fromJson(Map<String, dynamic> json) => GetAllProduct(
        id: json["id"],
        itemCode: json["itemCode"],
        barcode: json["barcode"],
        itemName: json["itemName"],
        categoryId: json["categoryId"],
        categoryName: json["categoryName"],
        itemClass: json["itemClass"],
        itemClassName: json["itemClassName"],
        purchaseRate: json["purchaseRate"],
        salesRate: json["salesRate"],
        mrp: json["mrp"],
        stock: json["stock"],
        tax: json["tax"],
        saleGstType: json["saleGstType"],
        purchaseGstType: json["purchaseGstType"],
        hsnCode: json["hsnCode"],
        regionalName: json["regionalName"],
        manufacturerId: json["manufacturerId"],
        manufacturerName: json["manufacturerName"],
        salesInclusive: json["salesInclusive"],
        purchaseInclusive: json["purchaseInclusive"],
        unit: json["unit"],
        netWeight: json["netWeight"],
        rack: json["rack"],
        cost: json["cost"],
        gstInPurchaseRate: json["gstInPurchaseRate"],
        gstInSalesRate: json["gstInSalesRate"],
        imageUrl: json["imageUrl"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        regionalLanguage: json["regionalLanguage"],
        switchToRegionalLanguage: json["switchToRegionalLanguage"],
        negativeStockEntry: json["negativeStockEntry"],
        variantType: json["variantType"],
        variantTypeName: json["variantTypeName"],
        baseUnit: json["baseUnit"],
        hasVariants: json["hasVariants"],
        variants: json["variants"] == null ? null : List<ItemVariant>.from(json["variants"].map((x) => ItemVariant.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "itemCode": itemCode,
        "barcode": barcode,
        "itemName": itemName,
        "categoryId": categoryId,
        "categoryName": categoryName,
        "itemClass": itemClass,
        "itemClassName": itemClassName,
        "purchaseRate": purchaseRate,
        "salesRate": salesRate,
        "mrp": mrp,
        "stock": stock,
        "tax": tax,
        "saleGstType": saleGstType,
        "purchaseGstType": purchaseGstType,
        "hsnCode": hsnCode,
        "regionalName": regionalName,
        "manufacturerId": manufacturerId,
        "manufacturerName": manufacturerName,
        "salesInclusive": salesInclusive,
        "purchaseInclusive": purchaseInclusive,
        "unit": unit,
        "netWeight": netWeight,
        "rack": rack,
        "cost": cost,
        "gstInPurchaseRate": gstInPurchaseRate,
        "gstInSalesRate": gstInSalesRate,
        "imageUrl": imageUrl,
        "branchId": branchId,
        "branchName": branchName,
        "regionalLanguage": regionalLanguage,
        "switchToRegionalLanguage": switchToRegionalLanguage,
        "negativeStockEntry": negativeStockEntry,
        "variantType": variantType,
        "variantTypeName": variantTypeName,
        "baseUnit": baseUnit,
        "hasVariants": hasVariants,
        "variants": variants == null ? null : List<dynamic>.from(variants!.map((x) => x.toJson())),
    };
}
