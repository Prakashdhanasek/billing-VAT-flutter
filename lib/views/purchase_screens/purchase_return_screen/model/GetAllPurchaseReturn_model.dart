// To parse this JSON data, do
//
//     final getAllPurchaseReturn = getAllPurchaseReturnFromJson(jsonString);

import 'dart:convert';

List<GetAllPurchaseReturn> getAllPurchaseReturnFromJson(String str) => List<GetAllPurchaseReturn>.from(json.decode(str).map((x) => GetAllPurchaseReturn.fromJson(x)));

String getAllPurchaseReturnToJson(List<GetAllPurchaseReturn> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

/// Paginated response wrapper for PurchaseReturn list API
class PurchaseReturnListResponse {
  final List<GetAllPurchaseReturn> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  PurchaseReturnListResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory PurchaseReturnListResponse.fromJson(Map<String, dynamic> json) {
    return PurchaseReturnListResponse(
      data: json["data"] == null
          ? []
          : List<GetAllPurchaseReturn>.from(
              json["data"].map((x) => GetAllPurchaseReturn.fromJson(x)),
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

class GetAllPurchaseReturn {
    int? purchaseReturnId;
    int? branchId;
    String? branchName;
    int? purchaseId;
    String? purchaseInvoiceNumber;
    DateTime? purchaseInvoiceDate;
    String? returnNumber;
    DateTime? returnDate;
    int? vendorId;
    String? vendorName;
    String? vendorCode;
    String? vendorContactPerson;
    String? vendorPhone;
    num? subTotal;
    num? taxAmount;
    num? grandTotal;
    num? netRefundAmount;
    String? reason;
    String? remarks;
    String? paymentType;
    String? taxType;
    num? totalItemsReturned;
    num? totalQuantityReturned;
    DateTime? createdDate;
    String? returnStatus;
    List<PurchaseReturnItem>? purchaseReturnItems;

    GetAllPurchaseReturn({
        this.purchaseReturnId,
        this.branchId,
        this.branchName,
        this.purchaseId,
        this.purchaseInvoiceNumber,
        this.purchaseInvoiceDate,
        this.returnNumber,
        this.returnDate,
        this.vendorId,
        this.vendorName,
        this.vendorCode,
        this.vendorContactPerson,
        this.vendorPhone,
        this.subTotal,
        this.taxAmount,
        this.grandTotal,
        this.netRefundAmount,
        this.reason,
        this.remarks,
        this.paymentType,
        this.taxType,
        this.totalItemsReturned,
        this.totalQuantityReturned,
        this.createdDate,
        this.returnStatus,
        this.purchaseReturnItems,
    });

    factory GetAllPurchaseReturn.fromJson(Map<String, dynamic> json) => GetAllPurchaseReturn(
        purchaseReturnId: json["purchaseReturnId"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        purchaseId: json["purchaseId"],
        purchaseInvoiceNumber: json["purchaseInvoiceNumber"],
        purchaseInvoiceDate: json["purchaseInvoiceDate"] == null ? null : DateTime.parse(json["purchaseInvoiceDate"]),
        returnNumber: json["returnNumber"],
        returnDate: json["returnDate"] == null ? null : DateTime.parse(json["returnDate"]),
        vendorId: json["vendorId"],
        vendorName: json["vendorName"],
        vendorCode: json["vendorCode"],
        vendorContactPerson: json["vendorContactPerson"],
        vendorPhone: json["vendorPhone"],
        subTotal: json["subTotal"],
        taxAmount: json["taxAmount"],
        grandTotal: json["grandTotal"],
        netRefundAmount: json["netRefundAmount"],
        reason: json["reason"],
        remarks: json["remarks"],
        paymentType: json["paymentType"],
        taxType: json["taxType"],
        totalItemsReturned: json["totalItemsReturned"],
        totalQuantityReturned: json["totalQuantityReturned"],
        createdDate: json["createdDate"] == null ? null : DateTime.parse(json["createdDate"]),
        returnStatus: json["returnStatus"],
        purchaseReturnItems: json["purchaseReturnItems"] == null ? [] : List<PurchaseReturnItem>.from(json["purchaseReturnItems"]!.map((x) => PurchaseReturnItem.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "purchaseReturnId": purchaseReturnId,
        "branchId": branchId,
        "branchName": branchName,
        "purchaseId": purchaseId,
        "purchaseInvoiceNumber": purchaseInvoiceNumber,
        "purchaseInvoiceDate": purchaseInvoiceDate?.toIso8601String(),
        "returnNumber": returnNumber,
        "returnDate": returnDate?.toIso8601String(),
        "vendorId": vendorId,
        "vendorName": vendorName,
        "vendorCode": vendorCode,
        "vendorContactPerson": vendorContactPerson,
        "vendorPhone": vendorPhone,
        "subTotal": subTotal,
        "taxAmount": taxAmount,
        "grandTotal": grandTotal,
        "netRefundAmount": netRefundAmount,
        "reason": reason,
        "remarks": remarks,
        "paymentType": paymentType,
        "taxType": taxType,
        "totalItemsReturned": totalItemsReturned,
        "totalQuantityReturned": totalQuantityReturned,
        "createdDate": createdDate?.toIso8601String(),
        "returnStatus": returnStatus,
        "purchaseReturnItems": purchaseReturnItems == null ? [] : List<dynamic>.from(purchaseReturnItems!.map((x) => x.toJson())),
    };
}

class PurchaseReturnItem {
    int? purchaseReturnItemId;
    int? purchaseItemId;
    int? itemId;
    String? itemName;
    String? itemImageUrl;
    String? itemCode;
    String? itemCategory;
    String? unit;
    num? purchasedQuantity;
    num? returnedQuantity;
    num? rate;
    num? taxPercent;
    num? taxAmount;
    bool? purchaseTaxInclusive;
    num? lineSubTotal;
    num? lineTotal;
    String? reason;
    int? variantId;
    num? multiplier;
    String? variantName;

    PurchaseReturnItem({
        this.purchaseReturnItemId,
        this.purchaseItemId,
        this.itemId,
        this.itemName,
        this.itemImageUrl,
        this.itemCode,
        this.itemCategory,
        this.unit,
        this.purchasedQuantity,
        this.returnedQuantity,
        this.rate,
        this.taxPercent,
        this.taxAmount,
        this.purchaseTaxInclusive,
        this.lineSubTotal,
        this.lineTotal,
        this.reason,
        this.variantId,
        this.multiplier,
        this.variantName,
    });

    factory PurchaseReturnItem.fromJson(Map<String, dynamic> json) => PurchaseReturnItem(
        purchaseReturnItemId: json["purchaseReturnItemId"],
        purchaseItemId: json["purchaseItemId"],
        itemId: json["itemId"],
        itemName: json["itemName"],
        itemImageUrl: json["itemImageUrl"],
        itemCode: json["itemCode"],
        itemCategory: json["itemCategory"],
        unit: json["unit"],
        purchasedQuantity: json["purchasedQuantity"],
        returnedQuantity: json["returnedQuantity"],
        rate: json["rate"],
        taxPercent: json["taxPercent"],
        taxAmount: json["taxAmount"],
        purchaseTaxInclusive: json["purchaseTaxInclusive"],
        lineSubTotal: json["lineSubTotal"],
        lineTotal: json["lineTotal"],
        reason: json["reason"],
        variantId: json["variantId"],
        multiplier: json["multiplier"],
        variantName: json["variantName"],
    );

    Map<String, dynamic> toJson() => {
        "purchaseReturnItemId": purchaseReturnItemId,
        "purchaseItemId": purchaseItemId,
        "itemId": itemId,
        "itemName": itemName,
        "itemImageUrl": itemImageUrl,
        "itemCode": itemCode,
        "itemCategory": itemCategory,
        "unit": unit,
        "purchasedQuantity": purchasedQuantity,
        "returnedQuantity": returnedQuantity,
        "rate": rate,
        "taxPercent": taxPercent,
        "taxAmount": taxAmount,
        "purchaseTaxInclusive": purchaseTaxInclusive,
        "lineSubTotal": lineSubTotal,
        "lineTotal": lineTotal,
        "reason": reason,
        "variantId": variantId,
        "multiplier": multiplier,
        "variantName": variantName,
    };
}
