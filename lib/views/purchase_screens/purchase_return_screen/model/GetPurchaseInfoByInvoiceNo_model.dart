// To parse this JSON data, do
//
//     final getPurchaseInfoByInvoiceNo = getPurchaseInfoByInvoiceNoFromJson(jsonString);

import 'dart:convert';

GetPurchaseInfoByInvoiceNo getPurchaseInfoByInvoiceNoFromJson(String str) => GetPurchaseInfoByInvoiceNo.fromJson(json.decode(str));

String getPurchaseInfoByInvoiceNoToJson(GetPurchaseInfoByInvoiceNo data) => json.encode(data.toJson());

class GetPurchaseInfoByInvoiceNo {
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
    String? gstType;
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

    GetPurchaseInfoByInvoiceNo({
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
        this.gstType,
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

    factory GetPurchaseInfoByInvoiceNo.fromJson(Map<String, dynamic> json) => GetPurchaseInfoByInvoiceNo(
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
        gstType: json["gstType"],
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
        "invoiceDate": invoiceDate?.toIso8601String(),
        "batchNo": batchNo,
        "subTotal": subTotal,
        "taxAmount": taxAmount,
        "sgstAmount": sgstAmount,
        "cgstAmount": cgstAmount,
        "igstAmount": igstAmount,
        "gstType": gstType,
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
    String? itemCode;
    String? imageUrl;
    String? variantName;
    int? variantId;
    num? multiplier;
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
    String? gstType;
    String? taxType;
    num? lineTotal;
    String? batchNo;
    DateTime? receivedDate;
    bool? saleTaxInclusive;
    bool? purchaseTaxInclusive;
    List<String>? serialNumbers;

    PurchaseItem({
        this.purchaseItemId,
        this.itemId,
        this.itemName,
        this.itemCode,
        this.imageUrl,
        this.variantName,
        this.variantId,
        this.multiplier,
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
        this.gstType,
        this.taxType,
        this.lineTotal,
        this.batchNo,
        this.receivedDate,
        this.saleTaxInclusive,
        this.purchaseTaxInclusive,
        this.serialNumbers,
    });

    factory PurchaseItem.fromJson(Map<String, dynamic> json) => PurchaseItem(
        purchaseItemId: json["purchaseItemId"],
        itemId: json["itemId"],
        itemName: json["itemName"],
        itemCode: json["itemCode"],
        imageUrl: json["itemImageUrl"],
        variantName: json["variantName"],
        variantId: json["variantId"],
        multiplier: json["multiplier"],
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
        gstType: json["gstType"],
        taxType: json["taxType"],
        lineTotal: json["lineTotal"],
        batchNo: json["batchNo"],
        receivedDate: json["receivedDate"] == null ? null : DateTime.parse(json["receivedDate"]),
        saleTaxInclusive: json["saleTaxInclusive"],
        purchaseTaxInclusive: json["purchaseTaxInclusive"],
        serialNumbers: json["serialNumbers"] == null ? null : List<String>.from(json["serialNumbers"].map((x) => x.toString())),
    );

    Map<String, dynamic> toJson() => {
        "purchaseItemId": purchaseItemId,
        "itemId": itemId,
        "itemName": itemName,
        "itemCode": itemCode,
        "itemImageUrl": imageUrl,
        "variantName": variantName,
        "variantId": variantId,
        "multiplier": multiplier,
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
        "gstType": gstType,
        "taxType": taxType,
        "lineTotal": lineTotal,
        "batchNo": batchNo,
        "receivedDate": receivedDate?.toIso8601String(),
        "saleTaxInclusive": saleTaxInclusive,
        "purchaseTaxInclusive": purchaseTaxInclusive,
        "serialNumbers": serialNumbers,
    };
}
