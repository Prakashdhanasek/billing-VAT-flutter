// To parse this JSON data, do
//
//     final getStockmovementHistory = getStockmovementHistoryFromJson(jsonString);

import 'dart:convert';

GetStockmovementHistory getStockmovementHistoryFromJson(String str) => GetStockmovementHistory.fromJson(json.decode(str));

String getStockmovementHistoryToJson(GetStockmovementHistory data) => json.encode(data.toJson());

class GetStockmovementHistory {
    int? itemId;
    String? itemCode;
    String? itemName;
    num? currentStock;
    List<Movement>? movements;

    GetStockmovementHistory({
        this.itemId,
        this.itemCode,
        this.itemName,
        this.currentStock,
        this.movements,
    });

    factory GetStockmovementHistory.fromJson(Map<String, dynamic> json) => GetStockmovementHistory(
        itemId: json["itemId"],
        itemCode: json["itemCode"],
        itemName: json["itemName"],
        currentStock: json["currentStock"],
        movements: json["movements"] == null ? [] : List<Movement>.from(json["movements"]!.map((x) => Movement.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "itemId": itemId,
        "itemCode": itemCode,
        "itemName": itemName,
        "currentStock": currentStock,
        "movements": movements == null ? [] : List<dynamic>.from(movements!.map((x) => x.toJson())),
    };
}

class Movement {
    String? movementType;
    String? referenceNumber;
    int? referenceId;
    num? quantityMoved;
    num? stockAfterMovement;
    num? rate;
    num? taxPercent;
    num? taxAmount;
    num? totalAmount;
    DateTime? movementDate;
    String? partyName;
    String? remarks;

    Movement({
        this.movementType,
        this.referenceNumber,
        this.referenceId,
        this.quantityMoved,
        this.stockAfterMovement,
        this.rate,
        this.taxPercent,
        this.taxAmount,
        this.totalAmount,
        this.movementDate,
        this.partyName,
        this.remarks,
    });

    factory Movement.fromJson(Map<String, dynamic> json) => Movement(
        movementType: json["movementType"],
        referenceNumber: json["referenceNumber"],
        referenceId: json["referenceId"],
        quantityMoved: json["quantityMoved"],
        stockAfterMovement: json["stockAfterMovement"],
        rate: json["rate"],
        taxPercent: json["taxPercent"],
        taxAmount: json["taxAmount"]?.toDouble(),
        totalAmount: json["totalAmount"]?.toDouble(),
        movementDate: json["movementDate"] == null ? null : DateTime.parse(json["movementDate"]),
        partyName: json["partyName"],
        remarks: json["remarks"],
    );

    Map<String, dynamic> toJson() => {
        "movementType": movementType,
        "referenceNumber": referenceNumber,
        "referenceId": referenceId,
        "quantityMoved": quantityMoved,
        "stockAfterMovement": stockAfterMovement,
        "rate": rate,
        "taxPercent": taxPercent,
        "taxAmount": taxAmount,
        "totalAmount": totalAmount,
        "movementDate": movementDate?.toIso8601String(),
        "partyName": partyName,
        "remarks": remarks,
    };
}
