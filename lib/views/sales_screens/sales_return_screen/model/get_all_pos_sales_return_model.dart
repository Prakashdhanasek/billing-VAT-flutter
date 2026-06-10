// To parse this JSON data, do
//
//     final getAllPosSalesReturn = getAllPosSalesReturnFromJson(jsonString);

import 'dart:convert';

List<GetAllPosSalesReturn> getAllPosSalesReturnFromJson(String str) => List<GetAllPosSalesReturn>.from(json.decode(str).map((x) => GetAllPosSalesReturn.fromJson(x)));

String getAllPosSalesReturnToJson(List<GetAllPosSalesReturn> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllPosSalesReturn {
    int? id;
    String? returnNumber;
    DateTime? returnDate;
    int? customerId;
    String? customerName;
    String? customerPhone;
    String? billNo;
    int? branchId;
    String? branchName;
    int? refundMethod;
    double? subtotal;
    double? tax;
    double? totalAmount;
    double? discount;
    String? taxType;
    double? cgstAmount;
    double? sgstAmount;
    double? igstAmount;
    String? totalInWords;
    List<SalesReturnItem>? items;
    StoreDetails? storeDetails;
    String? barcodeData;
    DateTime? createdAt;
    DateTime? updatedAt;
    String? createdByUserId;
    String? createdByUserName;
    String? createdByUserEmail;
    String? updatedByUserId;
    String? updatedByUserName;
    String? updatedByUserEmail;

    GetAllPosSalesReturn({
        this.id,
        this.returnNumber,
        this.returnDate,
        this.customerId,
        this.customerName,
        this.customerPhone,
        this.billNo,
        this.branchId,
        this.branchName,
        this.refundMethod,
        this.subtotal,
        this.tax,
        this.totalAmount,
        this.discount,
        this.taxType,
        this.cgstAmount,
        this.sgstAmount,
        this.igstAmount,
        this.totalInWords,
        this.items,
        this.storeDetails,
        this.barcodeData,
        this.createdAt,
        this.updatedAt,
        this.createdByUserId,
        this.createdByUserName,
        this.createdByUserEmail,
        this.updatedByUserId,
        this.updatedByUserName,
        this.updatedByUserEmail,
    });

    factory GetAllPosSalesReturn.fromJson(Map<String, dynamic> json) => GetAllPosSalesReturn(
        id: json["id"],
        returnNumber: json["returnNumber"],
        returnDate: json["returnDate"] == null ? null : DateTime.parse(json["returnDate"]),
        customerId: json["customerId"],
        customerName: json["customerName"],
        customerPhone: json["customerPhone"],
        billNo: json["billNo"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        refundMethod: json["refundMethod"],
        subtotal: (json["subtotal"] as num?)?.toDouble(),
        tax: (json["tax"] as num?)?.toDouble(),
        totalAmount: (json["totalAmount"] as num?)?.toDouble(),
        discount: (json["discount"] as num?)?.toDouble(),
        taxType: json["taxType"],
        cgstAmount: (json["cgstAmount"] as num?)?.toDouble(),
        sgstAmount: (json["sgstAmount"] as num?)?.toDouble(),
        igstAmount: (json["igstAmount"] as num?)?.toDouble(),
        totalInWords: json["totalInWords"],
        items: json["items"] == null ? null : List<SalesReturnItem>.from(json["items"].map((x) => SalesReturnItem.fromJson(x))),
        storeDetails: json["storeDetails"] == null ? null : StoreDetails.fromJson(json["storeDetails"]),
        barcodeData: json["barcodeData"],
        createdAt: json["createdAt"] == null ? null : DateTime.parse(json["createdAt"]),
        updatedAt: json["updatedAt"] == null ? null : DateTime.parse(json["updatedAt"]),
        createdByUserId: json["createdByUserId"],
        createdByUserName: json["createdByUserName"],
        createdByUserEmail: json["createdByUserEmail"],
        updatedByUserId: json["updatedByUserId"],
        updatedByUserName: json["updatedByUserName"],
        updatedByUserEmail: json["updatedByUserEmail"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "returnNumber": returnNumber,
        "returnDate": returnDate?.toIso8601String(),
        "customerId": customerId,
        "customerName": customerName,
        "customerPhone": customerPhone,
        "billNo": billNo,
        "branchId": branchId,
        "branchName": branchName,
        "refundMethod": refundMethod,
        "subtotal": subtotal,
        "tax": tax,
        "totalAmount": totalAmount,
        "discount": discount,
        "taxType": taxType,
        "cgstAmount": cgstAmount,
        "sgstAmount": sgstAmount,
        "igstAmount": igstAmount,
        "totalInWords": totalInWords,
        "items": items == null ? null : List<dynamic>.from(items!.map((x) => x.toJson())),
        "storeDetails": storeDetails?.toJson(),
        "barcodeData": barcodeData,
        "createdAt": createdAt?.toIso8601String(),
        "updatedAt": updatedAt?.toIso8601String(),
        "createdByUserId": createdByUserId,
        "createdByUserName": createdByUserName,
        "createdByUserEmail": createdByUserEmail,
        "updatedByUserId": updatedByUserId,
        "updatedByUserName": updatedByUserName,
        "updatedByUserEmail": updatedByUserEmail,
    };
}

class SalesReturnItem {
    int? id;
    int? itemId;
    String? itemName;
    String? regionalName;
    String? hsnCode;
    int? variantId;
    String? variantName;
    double? multiplier;
    double? quantity;
    double? mrp;
    double? rate;
    double? savings;
    double? discountPercent;
    double? taxPercent;
    double? tax;
    double? amount;
    String? reason;
    String? remarks;

    SalesReturnItem({
        this.id,
        this.itemId,
        this.itemName,
        this.regionalName,
        this.hsnCode,
        this.variantId,
        this.variantName,
        this.multiplier,
        this.quantity,
        this.mrp,
        this.rate,
        this.savings,
        this.discountPercent,
        this.taxPercent,
        this.tax,
        this.amount,
        this.reason,
        this.remarks,
    });

    /// Display name including variant if available
    String get displayName {
      if (variantName != null && variantName!.isNotEmpty) {
        return '${itemName ?? ""} - $variantName';
      }
      return itemName ?? '';
    }

    factory SalesReturnItem.fromJson(Map<String, dynamic> json) => SalesReturnItem(
        id: json["id"],
        itemId: json["itemId"],
        itemName: json["itemName"],
        regionalName: json["regionalName"],
        hsnCode: json["hsnCode"],
        variantId: json["variantId"],
        variantName: json["variantName"],
        multiplier: (json["multiplier"] as num?)?.toDouble(),
        quantity: (json["quantity"] as num?)?.toDouble(),
        mrp: (json["mrp"] as num?)?.toDouble(),
        rate: (json["rate"] as num?)?.toDouble(),
        savings: (json["savings"] as num?)?.toDouble(),
        discountPercent: (json["discountPercent"] as num?)?.toDouble(),
        taxPercent: (json["taxPercent"] as num?)?.toDouble(),
        tax: (json["tax"] as num?)?.toDouble(),
        amount: (json["amount"] as num?)?.toDouble(),
        reason: json["reason"],
        remarks: json["remarks"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "itemId": itemId,
        "itemName": itemName,
        "regionalName": regionalName,
        "hsnCode": hsnCode,
        "variantId": variantId,
        "variantName": variantName,
        "multiplier": multiplier,
        "quantity": quantity,
        "mrp": mrp,
        "rate": rate,
        "savings": savings,
        "discountPercent": discountPercent,
        "taxPercent": taxPercent,
        "tax": tax,
        "amount": amount,
        "reason": reason,
        "remarks": remarks,
    };
}

class StoreDetails {
    String? storeName;
    String? logo;
    String? address;
    String? city;
    String? phone;
    String? email;
    String? gstin;
    String? upiId;
    String? bankAccountNumber;

    StoreDetails({
        this.storeName,
        this.logo,
        this.address,
        this.city,
        this.phone,
        this.email,
        this.gstin,
        this.upiId,
        this.bankAccountNumber,
    });

    factory StoreDetails.fromJson(Map<String, dynamic> json) => StoreDetails(
        storeName: json["storeName"],
        logo: json["logo"],
        address: json["address"],
        city: json["city"],
        phone: json["phone"],
        email: json["email"],
        gstin: json["gstin"],
        upiId: json["upiId"],
        bankAccountNumber: json["bankAccountNumber"],
    );

    Map<String, dynamic> toJson() => {
        "storeName": storeName,
        "logo": logo,
        "address": address,
        "city": city,
        "phone": phone,
        "email": email,
        "gstin": gstin,
        "upiId": upiId,
        "bankAccountNumber": bankAccountNumber,
    };
}
