
class SalesReturnRequestModel {
  String? returnDate;
  String? billNo;
  int? refundMethod;
  List<Items>? items;

  SalesReturnRequestModel({this.returnDate, this.billNo, this.refundMethod, this.items});

  SalesReturnRequestModel.fromJson(Map<String, dynamic> json) {
    if(json["returnDate"] is String) {
      returnDate = json["returnDate"];
    }
    if(json["billNo"] is String) {
      billNo = json["billNo"];
    }
    if(json["refundMethod"] is num) {
      refundMethod = (json["refundMethod"] as num).toInt();
    }
    if(json["items"] is List) {
      items = json["items"] == null ? null : (json["items"] as List).map((e) => Items.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["returnDate"] = returnDate;
    _data["billNo"] = billNo;
    _data["refundMethod"] = refundMethod;
    if(items != null) {
      _data["items"] = items?.map((e) => e.toJson()).toList();
    }
    return _data;
  }
}

class Items {
  int? itemId;
  int? variantId;
  int? quantity;
  int? rate;
  int? tax;
  String? reason;
  String? remarks;
  List<String>? serialNumbers;

  Items({this.itemId, this.variantId, this.quantity, this.rate, this.tax, this.reason, this.remarks, this.serialNumbers});

  Items.fromJson(Map<String, dynamic> json) {
    if(json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if(json["variantId"] is num) {
      variantId = (json["variantId"] as num).toInt();
    }
    if(json["quantity"] is num) {
      quantity = (json["quantity"] as num).toInt();
    }
    if(json["rate"] is num) {
      rate = (json["rate"] as num).toInt();
    }
    if(json["tax"] is num) {
      tax = (json["tax"] as num).toInt();
    }
    if(json["reason"] is String) {
      reason = json["reason"];
    }
    if(json["remarks"] is String) {
      remarks = json["remarks"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["itemId"] = itemId;
    if(variantId != null) _data["variantId"] = variantId;
    _data["quantity"] = quantity;
    _data["rate"] = rate;
    _data["tax"] = tax;
    _data["reason"] = reason;
    _data["remarks"] = remarks;
    if (serialNumbers != null && serialNumbers!.isNotEmpty) {
      _data["serialNumbers"] = serialNumbers;
    }
    return _data;
  }
}