class GetReceiptNoteResponseModel {
  int? id;
  String? rnNumber;
  int? vendorId;
  String? vendorName;
  String? date;
  String? reference;
  List<Items>? items;
  String? createdAt;
  String? updatedAt;

  GetReceiptNoteResponseModel({
    this.id,
    this.rnNumber,
    this.vendorId,
    this.vendorName,
    this.date,
    this.reference,
    this.items,
    this.createdAt,
    this.updatedAt,
  });

  GetReceiptNoteResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["rnNumber"] is String) {
      rnNumber = json["rnNumber"];
    }
    if (json["vendorId"] is num) {
      vendorId = (json["vendorId"] as num).toInt();
    }
    if (json["vendorName"] is String) {
      vendorName = json["vendorName"];
    }
    if (json["date"] is String) {
      date = json["date"];
    }
    if (json["reference"] is String) {
      reference = json["reference"];
    }
    if (json["items"] is List) {
      items = json["items"] == null
          ? null
          : (json["items"] as List).map((e) => Items.fromJson(e)).toList();
    }
    if (json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
    if (json["updatedAt"] is String) {
      updatedAt = json["updatedAt"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["rnNumber"] = rnNumber;
    _data["vendorId"] = vendorId;
    _data["vendorName"] = vendorName;
    _data["date"] = date;
    _data["reference"] = reference;
    if (items != null) {
      _data["items"] = items?.map((e) => e.toJson()).toList();
    }
    _data["createdAt"] = createdAt;
    _data["updatedAt"] = updatedAt;
    return _data;
  }
}

class Items {
  int? id;
  int? itemId;
  String? itemName;
  int? receiptQty;
  int? currentStock;

  Items({
    this.id,
    this.itemId,
    this.itemName,
    this.receiptQty,
    this.currentStock,
  });

  Items.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if (json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if (json["receiptQty"] is num) {
      receiptQty = (json["receiptQty"] as num).toInt();
    }
    if (json["currentStock"] is num) {
      currentStock = (json["currentStock"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["itemId"] = itemId;
    _data["itemName"] = itemName;
    _data["receiptQty"] = receiptQty;
    _data["currentStock"] = currentStock;
    return _data;
  }
}
