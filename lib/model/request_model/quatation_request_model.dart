
class QuatationRequestModel {
  int? quotationId;
  int? customerId;
  int? branchId;
  String? quotationDate;
  double? subTotal;
  double? taxAmount;
  double? grandTotal;
  String? remarks;
  List<Items>? items;

  QuatationRequestModel({this.quotationId, this.customerId, this.branchId, this.quotationDate, this.subTotal, this.taxAmount, this.grandTotal, this.remarks, this.items});

  QuatationRequestModel.fromJson(Map<String, dynamic> json) {
    if(json["quotationId"] is num) {
      quotationId = (json["quotationId"] as num).toInt();
    }
    if(json["customerId"] is num) {
      customerId = (json["customerId"] as num).toInt();
    }
    if(json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if(json["quotationDate"] is String) {
      quotationDate = json["quotationDate"];
    }
    if(json["subTotal"] is num) {
      subTotal = (json["subTotal"] as num).toDouble();
    }
    if(json["taxAmount"] is num) {
      taxAmount = (json["taxAmount"] as num).toDouble();
    }
    if(json["grandTotal"] is num) {
      grandTotal = (json["grandTotal"] as num).toDouble();
    }
    if(json["remarks"] is String) {
      remarks = json["remarks"];
    }
    if(json["items"] is List) {
      items = json["items"] == null ? null : (json["items"] as List).map((e) => Items.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    if(quotationId != null) _data["quotationId"] = quotationId;
    _data["customerId"] = customerId;
    _data["branchId"] = branchId;
    _data["quotationDate"] = quotationDate;
    _data["subTotal"] = subTotal;
    _data["taxAmount"] = taxAmount;
    _data["grandTotal"] = grandTotal;
    _data["remarks"] = remarks;
    if(items != null) {
      _data["items"] = items?.map((e) => e.toJson()).toList();
    }
    return _data;
  }
}

class Items {
  int? itemId;
  int? variantId;
  double? multiplier;
  double? quantity;
  double? rate;
  double? tax;
  double? amount;

  Items({this.itemId, this.variantId, this.multiplier, this.quantity, this.rate, this.tax, this.amount});

  Items.fromJson(Map<String, dynamic> json) {
    if(json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if(json["variantId"] is num) {
      variantId = (json["variantId"] as num).toInt();
    }
    if(json["multiplier"] is num) {
      multiplier = (json["multiplier"] as num).toDouble();
    }
    if(json["quantity"] is num) {
      quantity = (json["quantity"] as num).toDouble();
    }
    if(json["rate"] is num) {
      rate = (json["rate"] as num).toDouble();
    }
    if(json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if(json["amount"] is num) {
      amount = (json["amount"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["itemId"] = itemId;
    if(variantId != null) _data["variantId"] = variantId;
    if(multiplier != null) _data["multiplier"] = multiplier;
    _data["quantity"] = quantity;
    _data["rate"] = rate;
    _data["tax"] = tax;
    _data["amount"] = amount;
    return _data;
  }
}