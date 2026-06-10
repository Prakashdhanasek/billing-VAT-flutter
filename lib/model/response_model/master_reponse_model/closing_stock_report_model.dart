// To parse this JSON data, do
//
//     final closingStockReportModel = closingStockReportModelFromJson(jsonString);

import 'dart:convert';

ClosingStockReportModel closingStockReportModelFromJson(String str) =>
    ClosingStockReportModel.fromJson(json.decode(str));

String closingStockReportModelToJson(ClosingStockReportModel data) =>
    json.encode(data.toJson());

class ClosingStockReportModel {
  String? toDate;
  int? productId;
  int? categoryId;
  int? manufacturerId;
  int? branchId;
  List<ClosingStockDetail>? details;
  ClosingStockTotal? total;

  ClosingStockReportModel({
    this.toDate,
    this.productId,
    this.categoryId,
    this.manufacturerId,
    this.branchId,
    this.details,
    this.total,
  });

  factory ClosingStockReportModel.fromJson(Map<String, dynamic> json) =>
      ClosingStockReportModel(
        toDate: json["toDate"],
        productId: json["productId"],
        categoryId: json["categoryId"],
        manufacturerId: json["manufacturerId"],
        branchId: json["branchId"],
        details: json["details"] == null
            ? []
            : List<ClosingStockDetail>.from(
                json["details"]!.map((x) => ClosingStockDetail.fromJson(x))),
        total: json["total"] == null
            ? null
            : ClosingStockTotal.fromJson(json["total"]),
      );

  Map<String, dynamic> toJson() => {
        "toDate": toDate,
        "productId": productId,
        "categoryId": categoryId,
        "manufacturerId": manufacturerId,
        "branchId": branchId,
        "details": details == null
            ? []
            : List<dynamic>.from(details!.map((x) => x.toJson())),
        "total": total?.toJson(),
      };
}

class ClosingStockDetail {
  int? slNo;
  String? itemCode;
  String? itemName;
  String? variantName;
  String? unit;
  num? mrp;
  num? quantity;
  num? pRate;
  num? stockValue;

  ClosingStockDetail({
    this.slNo,
    this.itemCode,
    this.itemName,
    this.variantName,
    this.unit,
    this.mrp,
    this.quantity,
    this.pRate,
    this.stockValue,
  });

  factory ClosingStockDetail.fromJson(Map<String, dynamic> json) =>
      ClosingStockDetail(
        slNo: json["slNo"],
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        variantName: json["variantName"],
        unit: json["unit"],
        mrp: json["mrp"],
        quantity: json["quantity"],
        pRate: json["pRate"],
        stockValue: json["stockValue"],
      );

  Map<String, dynamic> toJson() => {
        "slNo": slNo,
        "itemCode": itemCode,
        "itemName": itemName,
        "variantName": variantName,
        "unit": unit,
        "mrp": mrp,
        "quantity": quantity,
        "pRate": pRate,
        "stockValue": stockValue,
      };
}

class ClosingStockTotal {
  num? totalQuantity;
  num? totalPRate;
  num? totalStockValue;

  ClosingStockTotal({
    this.totalQuantity,
    this.totalPRate,
    this.totalStockValue,
  });

  factory ClosingStockTotal.fromJson(Map<String, dynamic> json) =>
      ClosingStockTotal(
        totalQuantity: json["totalQuantity"],
        totalPRate: json["totalPRate"],
        totalStockValue: json["totalStockValue"],
      );

  Map<String, dynamic> toJson() => {
        "totalQuantity": totalQuantity,
        "totalPRate": totalPRate,
        "totalStockValue": totalStockValue,
      };
}
