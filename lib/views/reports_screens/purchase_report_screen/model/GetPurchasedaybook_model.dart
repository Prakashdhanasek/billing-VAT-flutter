// To parse this JSON data, do
//
//     final getPurchasedaybook = getPurchasedaybookFromJson(jsonString);

import 'dart:convert';

GetPurchasedaybook getPurchasedaybookFromJson(String str) => GetPurchasedaybook.fromJson(json.decode(str));

String getPurchasedaybookToJson(GetPurchasedaybook data) => json.encode(data.toJson());

class GetPurchasedaybook {
    List<Item>? items;
    DaybookSummary? summary;

    GetPurchasedaybook({
        this.items,
        this.summary,
    });

    factory GetPurchasedaybook.fromJson(Map<String, dynamic> json) => GetPurchasedaybook(
        items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
        summary: json["summary"] == null ? null : DaybookSummary.fromJson(json["summary"]),
    );

    Map<String, dynamic> toJson() => {
        "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
        "summary": summary?.toJson(),
    };
}

class DaybookSummary {
    num? totalGrossAmount;
    num? totalDiscount;
    num? totalTaxableAmount;
    num? totalExempted;
    num? totalTaxAmount;
    num? totalRoundOff;
    num? totalCashDiscount;
    num? totalCashAmount;
    num? totalCardAmount;
    num? totalCreditAmount;
    num? totalBillAmount;
    num? totalRecords;

    DaybookSummary({
        this.totalGrossAmount,
        this.totalDiscount,
        this.totalTaxableAmount,
        this.totalExempted,
        this.totalTaxAmount,
        this.totalRoundOff,
        this.totalCashDiscount,
        this.totalCashAmount,
        this.totalCardAmount,
        this.totalCreditAmount,
        this.totalBillAmount,
        this.totalRecords,
    });

    factory DaybookSummary.fromJson(Map<String, dynamic> json) => DaybookSummary(
        totalGrossAmount: json["totalGrossAmount"],
        totalDiscount: json["totalDiscount"],
        totalTaxableAmount: json["totalTaxableAmount"],
        totalExempted: json["totalExempted"],
        totalTaxAmount: json["totalTaxAmount"],
        totalRoundOff: json["totalRoundOff"],
        totalCashDiscount: json["totalCashDiscount"],
        totalCashAmount: json["totalCashAmount"],
        totalCardAmount: json["totalCardAmount"],
        totalCreditAmount: json["totalCreditAmount"],
        totalBillAmount: json["totalBillAmount"],
        totalRecords: json["totalRecords"],
    );

    Map<String, dynamic> toJson() => {
        "totalGrossAmount": totalGrossAmount,
        "totalDiscount": totalDiscount,
        "totalTaxableAmount": totalTaxableAmount,
        "totalExempted": totalExempted,
        "totalTaxAmount": totalTaxAmount,
        "totalRoundOff": totalRoundOff,
        "totalCashDiscount": totalCashDiscount,
        "totalCashAmount": totalCashAmount,
        "totalCardAmount": totalCardAmount,
        "totalCreditAmount": totalCreditAmount,
        "totalBillAmount": totalBillAmount,
        "totalRecords": totalRecords,
    };
}

class Item {
    DateTime? invoiceDate;
    String? invoiceType;
    String? invoiceNo;
    dynamic refNo;
    String? mop;
    String? vendorCode;
    String? vendorName;
    String? gstin;
    String? taxType;
    String? contactNo;
    String? remarks;
    String? emailId;
    String? address;
    num? grossAmount;
    num? discount;
    num? taxableAmount;
    num? exempted;
    num? taxAmount;
    num? roundOff;
    num? cashDiscount;
    num? cashAmount;
    num? cardAmount;
    num? creditAmount;
    num? billAmount;

    Item({
        this.invoiceDate,
        this.invoiceType,
        this.invoiceNo,
        this.refNo,
        this.mop,
        this.vendorCode,
        this.vendorName,
        this.gstin,
        this.taxType,
        this.contactNo,
        this.remarks,
        this.emailId,
        this.address,
        this.grossAmount,
        this.discount,
        this.taxableAmount,
        this.exempted,
        this.taxAmount,
        this.roundOff,
        this.cashDiscount,
        this.cashAmount,
        this.cardAmount,
        this.creditAmount,
        this.billAmount,
    });

    factory Item.fromJson(Map<String, dynamic> json) => Item(
        invoiceDate: json["invoiceDate"] == null ? null : DateTime.parse(json["invoiceDate"]),
        invoiceType: json["invoiceType"],
        invoiceNo: json["invoiceNo"],
        refNo: json["refNo"],
        mop: json["mop"],
        vendorCode: json["vendorCode"],
        vendorName: json["vendorName"],
        gstin: json["gstin"],
        taxType: json["taxType"],
        contactNo: json["contactNo"],
        remarks: json["remarks"],
        emailId: json["emailId"],
        address: json["address"],
        grossAmount: json["grossAmount"],
        discount: json["discount"],
        taxableAmount: json["taxableAmount"],
        exempted: json["exempted"],
        taxAmount: json["taxAmount"],
        roundOff: json["roundOff"],
        cashDiscount: json["cashDiscount"],
        cashAmount: json["cashAmount"],
        cardAmount: json["cardAmount"],
        creditAmount: json["creditAmount"],
        billAmount: json["billAmount"],
    );

    Map<String, dynamic> toJson() => {
        "invoiceDate": invoiceDate?.toIso8601String(),
        "invoiceType": invoiceType,
        "invoiceNo": invoiceNo,
        "refNo": refNo,
        "mop": mop,
        "vendorCode": vendorCode,
        "vendorName": vendorName,
        "gstin": gstin,
        "taxType": taxType,
        "contactNo": contactNo,
        "remarks": remarks,
        "emailId": emailId,
        "address": address,
        "grossAmount": grossAmount,
        "discount": discount,
        "taxableAmount": taxableAmount,
        "exempted": exempted,
        "taxAmount": taxAmount,
        "roundOff": roundOff,
        "cashDiscount": cashDiscount,
        "cashAmount": cashAmount,
        "cardAmount": cardAmount,
        "creditAmount": creditAmount,
        "billAmount": billAmount,
    };
}
