class PurchaseReturnRequestModel {
  int? branchId;
  int? purchaseId;
  String? returnDate;
  int? vendorId;
  num? subTotal;
  num? taxAmount;
  num? grandTotal;
  String? reason;
  String? remarks;
   String? paymentType;
  String? taxType;
  List<PurchaseReturnItemRequest>? purchaseReturnItems;

  PurchaseReturnRequestModel({
    this.branchId,
    this.purchaseId,
    this.returnDate,
    this.vendorId,
    this.subTotal,
    this.taxAmount,
    this.grandTotal,
    this.reason,
    this.remarks,
    this.paymentType,
    this.taxType,

    this.purchaseReturnItems,
  });

  PurchaseReturnRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["purchaseId"] is num) {
      purchaseId = (json["purchaseId"] as num).toInt();
    }
    if (json["returnDate"] is String) {
      returnDate = json["returnDate"];
    }
    if (json["vendorId"] is num) {
      vendorId = (json["vendorId"] as num).toInt();
    }
    if (json["subTotal"] is num) {
      subTotal = json["subTotal"];
    }
    if (json["taxAmount"] is num) {
      taxAmount = json["taxAmount"];
    }
    if (json["grandTotal"] is num) {
      grandTotal = json["grandTotal"];
    }
    if (json["reason"] is String) {
      reason = json["reason"];
    }
    if (json["remarks"] is String) {
      remarks = json["remarks"];
    }
    if (json["paymentType"] is String) {
      paymentType = json["paymentType"];
    }
    if (json["taxType"] is String) {
      taxType = json["taxType"];
    }

    if (json["purchaseReturnItems"] is List) {
      purchaseReturnItems = json["purchaseReturnItems"] == null
          ? null
          : (json["purchaseReturnItems"] as List)
              .map((e) => PurchaseReturnItemRequest.fromJson(e))
              .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["branchId"] = branchId;
    data["purchaseId"] = purchaseId;
    data["returnDate"] = returnDate;
    data["vendorId"] = vendorId;
    data["subTotal"] = subTotal;
    data["taxAmount"] = taxAmount;
    data["grandTotal"] = grandTotal;
    data["reason"] = reason;
    data["remarks"] = remarks;
    data["paymentType"] = paymentType;
    data["taxType"] = taxType;
    if (purchaseReturnItems != null) {
      data["purchaseReturnItems"] = purchaseReturnItems?.map((e) => e.toJson()).toList();
    }
    return data;
  }
}

class PurchaseReturnItemRequest {
  int? purchaseItemId;
  int? itemId;
  num? quantity;
  String? reason;
  List<String>? serialNumbers;

  PurchaseReturnItemRequest({
    this.purchaseItemId,
    this.itemId,
    this.quantity,
    this.reason,
    this.serialNumbers,
  });

  PurchaseReturnItemRequest.fromJson(Map<String, dynamic> json) {
    if (json["purchaseItemId"] is num) {
      purchaseItemId = (json["purchaseItemId"] as num).toInt();
    }
    if (json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if (json["quantity"] is num) {
      quantity = json["quantity"];
    }
    if (json["reason"] is String) {
      reason = json["reason"];
    }
    if (json["serialNumbers"] is List) {
      serialNumbers = List<String>.from(json["serialNumbers"].map((x) => x.toString()));
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["purchaseItemId"] = purchaseItemId;
    data["itemId"] = itemId;
    data["quantity"] = quantity;
    data["reason"] = reason;
    if (serialNumbers != null && serialNumbers!.isNotEmpty) {
      data["serialNumbers"] = serialNumbers;
    }
    return data;
  }
}
