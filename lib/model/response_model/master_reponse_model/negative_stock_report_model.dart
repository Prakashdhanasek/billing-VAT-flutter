import 'dart:convert';

NegativeStockReportModel negativeStockReportModelFromJson(String str) =>
    NegativeStockReportModel.fromJson(json.decode(str));

String negativeStockReportModelToJson(NegativeStockReportModel data) =>
    json.encode(data.toJson());

class NegativeStockReportModel {
  String? toDate;
  int? branchId;
  int? totalItems;
  List<NegativeStockDetail>? rows;

  NegativeStockReportModel({
    this.toDate,
    this.branchId,
    this.totalItems,
    this.rows,
  });

  factory NegativeStockReportModel.fromJson(Map<String, dynamic> json) =>
      NegativeStockReportModel(
        toDate: json["toDate"],
        branchId: json["branchId"],
        totalItems: json["totalItems"],
        rows: json["rows"] == null
            ? []
            : List<NegativeStockDetail>.from(
                json["rows"]!.map((x) => NegativeStockDetail.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "toDate": toDate,
        "branchId": branchId,
        "totalItems": totalItems,
        "rows": rows == null
            ? []
            : List<dynamic>.from(rows!.map((x) => x.toJson())),
      };
}

class NegativeStockDetail {
  int? slNo;
  int? itemId;
  int? variantId;
  String? itemCode;
  String? itemName;
  String? variantName;
  String? unit;
  String? category;
  num? stock;
  num? saleRate;
  num? purchaseRate;

  NegativeStockDetail({
    this.slNo,
    this.itemId,
    this.variantId,
    this.itemCode,
    this.itemName,
    this.variantName,
    this.unit,
    this.category,
    this.stock,
    this.saleRate,
    this.purchaseRate,
  });

  factory NegativeStockDetail.fromJson(Map<String, dynamic> json) =>
      NegativeStockDetail(
        slNo: json["slNo"],
        itemId: json["itemId"],
        variantId: json["variantId"],
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        variantName: json["variantName"],
        unit: json["unit"],
        category: json["category"],
        stock: json["stock"],
        saleRate: json["saleRate"],
        purchaseRate: json["purchaseRate"],
      );

  Map<String, dynamic> toJson() => {
        "slNo": slNo,
        "itemId": itemId,
        "variantId": variantId,
        "itemCode": itemCode,
        "itemName": itemName,
        "variantName": variantName,
        "unit": unit,
        "category": category,
        "stock": stock,
        "saleRate": saleRate,
        "purchaseRate": purchaseRate,
      };
}
