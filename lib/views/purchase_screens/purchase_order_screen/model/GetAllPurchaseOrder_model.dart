// To parse this JSON data, do
//
//     final getAllPurchaseOrder = getAllPurchaseOrderFromJson(jsonString);

import 'dart:convert';

List<GetAllPurchaseOrder> getAllPurchaseOrderFromJson(String str) => List<GetAllPurchaseOrder>.from(json.decode(str).map((x) => GetAllPurchaseOrder.fromJson(x)));

String getAllPurchaseOrderToJson(List<GetAllPurchaseOrder> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

/// Paginated response wrapper for Purchase Order list API
class PurchaseOrderListResponse {
  final List<GetAllPurchaseOrder> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  PurchaseOrderListResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory PurchaseOrderListResponse.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderListResponse(
      data: json["data"] == null
          ? []
          : List<GetAllPurchaseOrder>.from(
              json["data"].map((x) => GetAllPurchaseOrder.fromJson(x)),
            ),
      page: json["page"] ?? 1,
      pageSize: json["pageSize"] ?? 20,
      totalCount: json["totalCount"] ?? 0,
      totalPages: json["totalPages"] ?? 1,
      hasNextPage: json["hasNextPage"] ?? false,
      hasPreviousPage: json["hasPreviousPage"] ?? false,
    );
  }
}

class GetAllPurchaseOrder {
    int? purchaseOrderId;
    int? branchId;
    String? branchName;
    int? vendorId;
    String? vendorName;
    String? orderNumber;
    DateTime? orderDate;
    num? subTotal;
    num? taxAmount;
    num? sgstAmount;
    num? cgstAmount;
    num? igstAmount;
    String? taxType;
    num? discountAmount;
    num? grandTotal;
    String? paymentType;
    String? remarks;
    DateTime? createdDate;
    int? convertedToPurchaseId;
    bool? isConverted;
    List<PurchaseOrderItem>? purchaseOrderItems;

    GetAllPurchaseOrder({
        this.purchaseOrderId,
        this.branchId,
        this.branchName,
        this.vendorId,
        this.vendorName,
        this.orderNumber,
        this.orderDate,
        this.subTotal,
        this.taxAmount,
        this.sgstAmount,
        this.cgstAmount,
        this.igstAmount,
        this.taxType,
        this.discountAmount,
        this.grandTotal,
        this.paymentType,
        this.remarks,
        this.createdDate,
        this.convertedToPurchaseId,
        this.isConverted,
        this.purchaseOrderItems,
    });

    factory GetAllPurchaseOrder.fromJson(Map<String, dynamic> json) => GetAllPurchaseOrder(
        purchaseOrderId: json["purchaseOrderId"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        vendorId: json["vendorId"],
        vendorName: json["vendorName"],
        orderNumber: json["orderNumber"],
        orderDate: json["orderDate"] == null ? null : DateTime.parse(json["orderDate"]),
        subTotal: json["subTotal"],
        taxAmount: json["taxAmount"],
        sgstAmount: json["sgstAmount"],
        cgstAmount: json["cgstAmount"],
        igstAmount: json["igstAmount"],
        taxType: json["taxType"],
        discountAmount: json["discountAmount"],
        grandTotal: json["grandTotal"],
        paymentType: json["paymentType"],
        remarks: json["remarks"],
        createdDate: json["createdDate"] == null ? null : DateTime.parse(json["createdDate"]),
        convertedToPurchaseId: json["convertedToPurchaseId"],
        isConverted: json["isConverted"],
        purchaseOrderItems: json["purchaseOrderItems"] == null ? [] : List<PurchaseOrderItem>.from(json["purchaseOrderItems"]!.map((x) => PurchaseOrderItem.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "purchaseOrderId": purchaseOrderId,
        "branchId": branchId,
        "branchName": branchName,
        "vendorId": vendorId,
        "vendorName": vendorName,
        "orderNumber": orderNumber,
        "orderDate": orderDate?.toIso8601String(),
        "subTotal": subTotal,
        "taxAmount": taxAmount,
        "sgstAmount": sgstAmount,
        "cgstAmount": cgstAmount,
        "igstAmount": igstAmount,
        "taxType": taxType,
        "discountAmount": discountAmount,
        "grandTotal": grandTotal,
        "paymentType": paymentType,
        "remarks": remarks,
        "createdDate": createdDate?.toIso8601String(),
        "convertedToPurchaseId": convertedToPurchaseId,
        "isConverted": isConverted,
        "purchaseOrderItems": purchaseOrderItems == null ? [] : List<dynamic>.from(purchaseOrderItems!.map((x) => x.toJson())),
    };
}

class PurchaseOrderItem {
    int? purchaseOrderItemId;
    int? itemId;
    String? itemName;
    String? itemImageUrl;
    String? itemCode;
    num? quantity;
    num? rate;
    num? saleRate;
    num? mrp;
    num? cost;
    num? costInc;
    num? gross;
    num? discountPercent;
    num? discountAmount;
    num? taxPercent;
    num? taxAmount;
    num? sgstAmount;
    num? cgstAmount;
    num? igstAmount;
    String? taxType;
    num? lineTotal;
    bool? saleTaxInclusive;
    bool? purchaseTaxInclusive;
    int? variantId;
    num? multiplier;
    String? variantName;

    PurchaseOrderItem({
        this.purchaseOrderItemId,
        this.itemId,
        this.itemName,
        this.itemImageUrl,
        this.itemCode,
        this.quantity,
        this.rate,
        this.saleRate,
        this.mrp,
        this.cost,
        this.costInc,
        this.gross,
        this.discountPercent,
        this.discountAmount,
        this.taxPercent,
        this.taxAmount,
        this.sgstAmount,
        this.cgstAmount,
        this.igstAmount,
        this.taxType,
        this.lineTotal,
        this.saleTaxInclusive,
        this.purchaseTaxInclusive,
        this.variantId,
        this.multiplier,
        this.variantName,
    });

    factory PurchaseOrderItem.fromJson(Map<String, dynamic> json) => PurchaseOrderItem(
        purchaseOrderItemId: json["purchaseOrderItemId"],
        itemId: json["itemId"],
        itemName: json["itemName"],
        itemImageUrl: json["itemImageUrl"],
        itemCode: json["itemCode"],
        quantity: json["quantity"],
        rate: json["rate"],
        saleRate: json["saleRate"],
        mrp: json["mrp"],
        cost: json["cost"],
        costInc: json["costInc"],
        gross: json["gross"],
        discountPercent: json["discountPercent"],
        discountAmount: json["discountAmount"],
        taxPercent: json["taxPercent"],
        taxAmount: json["taxAmount"],
        sgstAmount: json["sgstAmount"],
        cgstAmount: json["cgstAmount"],
        igstAmount: json["igstAmount"],
        taxType: json["taxType"],
        lineTotal: json["lineTotal"],
        saleTaxInclusive: json["saleTaxInclusive"],
        purchaseTaxInclusive: json["purchaseTaxInclusive"],
        variantId: json["variantId"],
        multiplier: json["multiplier"],
        variantName: json["variantName"],
    );

    Map<String, dynamic> toJson() => {
        "purchaseOrderItemId": purchaseOrderItemId,
        "itemId": itemId,
        "itemName": itemName,
        "itemImageUrl": itemImageUrl,
        "itemCode": itemCode,
        "quantity": quantity,
        "rate": rate,
        "saleRate": saleRate,
        "mrp": mrp,
        "cost": cost,
        "costInc": costInc,
        "gross": gross,
        "discountPercent": discountPercent,
        "discountAmount": discountAmount,
        "taxPercent": taxPercent,
        "taxAmount": taxAmount,
        "sgstAmount": sgstAmount,
        "cgstAmount": cgstAmount,
        "igstAmount": igstAmount,
        "taxType": taxType,
        "lineTotal": lineTotal,
        "saleTaxInclusive": saleTaxInclusive,
        "purchaseTaxInclusive": purchaseTaxInclusive,
        "variantId": variantId,
        "multiplier": multiplier,
        "variantName": variantName,
    };
}
