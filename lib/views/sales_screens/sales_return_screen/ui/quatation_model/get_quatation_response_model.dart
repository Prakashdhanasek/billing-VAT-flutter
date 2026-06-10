
class GetQuatationResponseModel {
  int? quotationId;
  int? customerId;
  String? customerName;
  String? customerMobile;
  String? customerEmail;
  String? customerLocation;
  int? branchId;
  String? branchName;
  String? quotationNo;
  String? quotationDate;
  double? subTotal;
  double? taxAmount;
  double? grandTotal;
  String? remarks;
  List<Items>? items;
  String? createdDate;
  String? updatedAt;
  String? createdByUserId;
  String? createdByUserName;
  String? createdByUserEmail;
  String? updatedByUserId;
  String? updatedByUserName;
  String? updatedByUserEmail;
  bool? isConvertedToSale;
  int? convertedSaleId;
  String? convertedAt;

  GetQuatationResponseModel({
    this.quotationId,
    this.customerId,
    this.customerName,
    this.customerMobile,
    this.customerEmail,
    this.customerLocation,
    this.branchId,
    this.branchName,
    this.quotationNo,
    this.quotationDate,
    this.subTotal,
    this.taxAmount,
    this.grandTotal,
    this.remarks,
    this.items,
    this.createdDate,
    this.updatedAt,
    this.createdByUserId,
    this.createdByUserName,
    this.createdByUserEmail,
    this.updatedByUserId,
    this.updatedByUserName,
    this.updatedByUserEmail,
    this.isConvertedToSale,
    this.convertedSaleId,
    this.convertedAt,
  });

  GetQuatationResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["quotationId"] is num) {
      quotationId = (json["quotationId"] as num).toInt();
    }
    if(json["customerId"] is num) {
      customerId = (json["customerId"] as num).toInt();
    }
    if(json["customerName"] is String) {
      customerName = json["customerName"];
    }
    if(json["customerMobile"] is String) {
      customerMobile = json["customerMobile"];
    }
    if(json["customerEmail"] is String) {
      customerEmail = json["customerEmail"];
    }
    if(json["customerLocation"] is String) {
      customerLocation = json["customerLocation"];
    }
    if(json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if(json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if(json["quotationNo"] is String) {
      quotationNo = json["quotationNo"];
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
    if(json["createdDate"] is String) {
      createdDate = json["createdDate"];
    }
    if(json["updatedAt"] is String) {
      updatedAt = json["updatedAt"];
    }
    if(json["createdByUserId"] is String) {
      createdByUserId = json["createdByUserId"];
    }
    if(json["createdByUserName"] is String) {
      createdByUserName = json["createdByUserName"];
    }
    if(json["createdByUserEmail"] is String) {
      createdByUserEmail = json["createdByUserEmail"];
    }
    if(json["updatedByUserId"] is String) {
      updatedByUserId = json["updatedByUserId"];
    }
    if(json["updatedByUserName"] is String) {
      updatedByUserName = json["updatedByUserName"];
    }
    if(json["updatedByUserEmail"] is String) {
      updatedByUserEmail = json["updatedByUserEmail"];
    }
    if(json["isConvertedToSale"] is bool) {
      isConvertedToSale = json["isConvertedToSale"];
    }
    if(json["convertedSaleId"] is num) {
      convertedSaleId = (json["convertedSaleId"] as num).toInt();
    }
    if(json["convertedAt"] is String) {
      convertedAt = json["convertedAt"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["quotationId"] = quotationId;
    _data["customerId"] = customerId;
    _data["customerName"] = customerName;
    _data["customerMobile"] = customerMobile;
    _data["customerEmail"] = customerEmail;
    _data["customerLocation"] = customerLocation;
    _data["branchId"] = branchId;
    _data["branchName"] = branchName;
    _data["quotationNo"] = quotationNo;
    _data["quotationDate"] = quotationDate;
    _data["subTotal"] = subTotal;
    _data["taxAmount"] = taxAmount;
    _data["grandTotal"] = grandTotal;
    _data["remarks"] = remarks;
    if(items != null) {
      _data["items"] = items?.map((e) => e.toJson()).toList();
    }
    _data["createdDate"] = createdDate;
    _data["updatedAt"] = updatedAt;
    _data["createdByUserId"] = createdByUserId;
    _data["createdByUserName"] = createdByUserName;
    _data["createdByUserEmail"] = createdByUserEmail;
    _data["updatedByUserId"] = updatedByUserId;
    _data["updatedByUserName"] = updatedByUserName;
    _data["updatedByUserEmail"] = updatedByUserEmail;
    _data["isConvertedToSale"] = isConvertedToSale;
    _data["convertedSaleId"] = convertedSaleId;
    _data["convertedAt"] = convertedAt;
    return _data;
  }
}

class Items {
  int? id;
  int? quotationId;
  int? itemId;
  String? itemName;
  int? variantId;
  String? variantName;
  double? multiplier;
  int? quantity;
  double? rate;
  double? tax;
  double? amount;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;

  Items({
    this.id,
    this.quotationId,
    this.itemId,
    this.itemName,
    this.variantId,
    this.variantName,
    this.multiplier,
    this.quantity,
    this.rate,
    this.tax,
    this.amount,
    this.serialNumberAvailable,
    this.serialNumbers,
  });

  Items.fromJson(Map<String, dynamic> json) {
    if(json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if(json["quotationId"] is num) {
      quotationId = (json["quotationId"] as num).toInt();
    }
    if(json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if(json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if(json["variantId"] is num) {
      variantId = (json["variantId"] as num).toInt();
    }
    if(json["variantName"] is String) {
      variantName = json["variantName"];
    }
    if(json["multiplier"] is num) {
      multiplier = (json["multiplier"] as num).toDouble();
    }
    if(json["quantity"] is num) {
      quantity = (json["quantity"] as num).toInt();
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
    if(json["serialNumberAvailable"] is bool) {
      serialNumberAvailable = json["serialNumberAvailable"];
    }
    if(json["serialNumbers"] is List) {
      serialNumbers = (json["serialNumbers"] as List).map((e) => e.toString()).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["quotationId"] = quotationId;
    _data["itemId"] = itemId;
    _data["itemName"] = itemName;
    if(variantId != null) _data["variantId"] = variantId;
    if(variantName != null) _data["variantName"] = variantName;
    if(multiplier != null) _data["multiplier"] = multiplier;
    _data["quantity"] = quantity;
    _data["rate"] = rate;
    _data["tax"] = tax;
    _data["amount"] = amount;
    if(serialNumberAvailable != null) _data["serialNumberAvailable"] = serialNumberAvailable;
    if(serialNumbers != null) _data["serialNumbers"] = serialNumbers;
    return _data;
  }
}