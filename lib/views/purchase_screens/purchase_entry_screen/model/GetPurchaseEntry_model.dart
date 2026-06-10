// To parse this JSON data, do
//
//     final getAllPurchaseEntry = getAllPurchaseEntryFromJson(jsonString);

import 'dart:convert';

List<GetAllPurchaseEntry> getAllPurchaseEntryFromJson(String str) => List<GetAllPurchaseEntry>.from(json.decode(str).map((x) => GetAllPurchaseEntry.fromJson(x)));

String getAllPurchaseEntryToJson(List<GetAllPurchaseEntry> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

/// Paginated response wrapper for Purchase list API
class PurchaseListResponse {
  final List<GetAllPurchaseEntry> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  PurchaseListResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory PurchaseListResponse.fromJson(Map<String, dynamic> json) {
    return PurchaseListResponse(
      data: json["data"] == null
          ? []
          : List<GetAllPurchaseEntry>.from(
              json["data"].map((x) => GetAllPurchaseEntry.fromJson(x)),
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

class GetAllPurchaseEntry {
    int? purchaseId;
    int? branchId;
    String? branchName;
    int? vendorId;
    String? vendorName;
    String? invoiceNumber;
    DateTime? invoiceDate;
    String? batchNo;
    num? subTotal;
    num? taxAmount;
    num? sgstAmount;
    num? cgstAmount;
    num? igstAmount;
    String? taxType;
    num? discountAmount;
    num? grandTotal;
    num? returnedQuantityTotal;
    num? returnSubTotal;
    num? returnTaxAmount;
    num? returnGrandTotal;
    num? finalSubTotal;
    num? finalTaxAmount;
    num? finalGrandTotal;
    String? paymentType;
    String? remarks;
    DateTime? createdDate;
    String? createdByUserId;
    String? createdByUserName;
    String? createdByUserEmail;
    String? updatedByUserId;
    String? updatedByUserName;
    String? updatedByUserEmail;
    DateTime? updatedAt;
    List<PurchaseItem>? purchaseItems;

    GetAllPurchaseEntry({
        this.purchaseId,
        this.branchId,
        this.branchName,
        this.vendorId,
        this.vendorName,
        this.invoiceNumber,
        this.invoiceDate,
        this.batchNo,
        this.subTotal,
        this.taxAmount,
        this.sgstAmount,
        this.cgstAmount,
        this.igstAmount,
        this.taxType,
        this.discountAmount,
        this.grandTotal,
        this.returnedQuantityTotal,
        this.returnSubTotal,
        this.returnTaxAmount,
        this.returnGrandTotal,
        this.finalSubTotal,
        this.finalTaxAmount,
        this.finalGrandTotal,
        this.paymentType,
        this.remarks,
        this.createdDate,
        this.createdByUserId,
        this.createdByUserName,
        this.createdByUserEmail,
        this.updatedByUserId,
        this.updatedByUserName,
        this.updatedByUserEmail,
        this.updatedAt,
        this.purchaseItems,
    });

    factory GetAllPurchaseEntry.fromJson(Map<String, dynamic> json) => GetAllPurchaseEntry(
        purchaseId: json["purchaseId"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        vendorId: json["vendorId"],
        vendorName: json["vendorName"],
        invoiceNumber: json["invoiceNumber"],
        invoiceDate: json["invoiceDate"] == null ? null : DateTime.parse(json["invoiceDate"]),
        batchNo: json["batchNo"],
        subTotal: json["subTotal"],
        taxAmount: json["taxAmount"],
        sgstAmount: json["sgstAmount"],
        cgstAmount: json["cgstAmount"],
        igstAmount: json["igstAmount"],
        taxType: json["taxType"],
        discountAmount: json["discountAmount"],
        grandTotal: json["grandTotal"],
        returnedQuantityTotal: json["returnedQuantityTotal"],
        returnSubTotal: json["returnSubTotal"],
        returnTaxAmount: json["returnTaxAmount"],
        returnGrandTotal: json["returnGrandTotal"],
        finalSubTotal: json["finalSubTotal"],
        finalTaxAmount: json["finalTaxAmount"],
        finalGrandTotal: json["finalGrandTotal"],
        paymentType: json["paymentType"],
        remarks: json["remarks"],
        createdDate: json["createdDate"] == null ? null : DateTime.parse(json["createdDate"]),
        createdByUserId: json["createdByUserId"],
        createdByUserName: json["createdByUserName"],
        createdByUserEmail: json["createdByUserEmail"],
        updatedByUserId: json["updatedByUserId"],
        updatedByUserName: json["updatedByUserName"],
        updatedByUserEmail: json["updatedByUserEmail"],
        updatedAt: json["updatedAt"] == null ? null : DateTime.parse(json["updatedAt"]),
        purchaseItems: json["purchaseItems"] == null ? [] : List<PurchaseItem>.from(json["purchaseItems"]!.map((x) => PurchaseItem.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "purchaseId": purchaseId,
        "branchId": branchId,
        "branchName": branchName,
        "vendorId": vendorId,
        "vendorName": vendorName,
        "invoiceNumber": invoiceNumber,
        "batchNo": batchNo,
        "invoiceDate": invoiceDate?.toIso8601String(),
        "subTotal": subTotal,
        "taxAmount": taxAmount,
        "sgstAmount": sgstAmount,
        "cgstAmount": cgstAmount,
        "igstAmount": igstAmount,
        "taxType": taxType,
        "discountAmount": discountAmount,
        "grandTotal": grandTotal,
        "returnedQuantityTotal": returnedQuantityTotal,
        "returnSubTotal": returnSubTotal,
        "returnTaxAmount": returnTaxAmount,
        "returnGrandTotal": returnGrandTotal,
        "finalSubTotal": finalSubTotal,
        "finalTaxAmount": finalTaxAmount,
        "finalGrandTotal": finalGrandTotal,
        "paymentType": paymentType,
        "remarks": remarks,
        "createdDate": createdDate?.toIso8601String(),
        "createdByUserId": createdByUserId,
        "createdByUserName": createdByUserName,
        "createdByUserEmail": createdByUserEmail,
        "updatedByUserId": updatedByUserId,
        "updatedByUserName": updatedByUserName,
        "updatedByUserEmail": updatedByUserEmail,
        "updatedAt": updatedAt?.toIso8601String(),
        "purchaseItems": purchaseItems == null ? [] : List<dynamic>.from(purchaseItems!.map((x) => x.toJson())),
    };
}

class PurchaseItem {
    int? purchaseItemId;
    int? itemId;
    String? itemName;
    String? itemImageUrl;
    String? itemCode;
    num? quantity;
    num? returnedQuantity;
    num? availableQuantity;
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
    String? batchNo;
    DateTime? receivedDate;
    bool? saleTaxInclusive;
    bool? purchaseTaxInclusive;
    int? variantId;
    num? multiplier;
    String? variantName;

    PurchaseItem({
        this.purchaseItemId,
        this.itemId,
        this.itemName,
        this.itemImageUrl,
        this.itemCode,
        this.quantity,
        this.returnedQuantity,
        this.availableQuantity,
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
        this.batchNo,
        this.receivedDate,
        this.saleTaxInclusive,
        this.purchaseTaxInclusive,
        this.variantId,
        this.multiplier,
        this.variantName,
    });

    factory PurchaseItem.fromJson(Map<String, dynamic> json) => PurchaseItem(
        purchaseItemId: json["purchaseItemId"],
        itemId: json["itemId"],
        itemName: json["itemName"],
        itemImageUrl: json["itemImageUrl"],
        itemCode: json["itemCode"],
        quantity: json["quantity"],
        returnedQuantity: json["returnedQuantity"],
        availableQuantity: json["availableQuantity"],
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
        batchNo: json["batchNo"],
        receivedDate: json["receivedDate"] == null ? null : DateTime.parse(json["receivedDate"]),
        saleTaxInclusive: json["saleTaxInclusive"],
        purchaseTaxInclusive: json["purchaseTaxInclusive"],
        variantId: json["variantId"],
        multiplier: json["multiplier"],
        variantName: json["variantName"],
    );

    Map<String, dynamic> toJson() => {
        "purchaseItemId": purchaseItemId,
        "itemId": itemId,
        "itemName": itemName,
        "itemImageUrl": itemImageUrl,
        "itemCode": itemCode,
        "quantity": quantity,
        "returnedQuantity": returnedQuantity,
        "availableQuantity": availableQuantity,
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
        "batchNo": batchNo,
        "receivedDate": receivedDate?.toIso8601String(),
        "saleTaxInclusive": saleTaxInclusive,
        "purchaseTaxInclusive": purchaseTaxInclusive,
        "variantId": variantId,
        "multiplier": multiplier,
        "variantName": variantName,
    };
}
