class TableKotsResponseModel {
  String? tableNo;
  String? tableName;
  int? branchId;
  int? totalKots;
  List<TableKotDetail>? kots;

  TableKotsResponseModel({
    this.tableNo,
    this.tableName,
    this.branchId,
    this.totalKots,
    this.kots,
  });

  TableKotsResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["tableNo"] is String) {
      tableNo = json["tableNo"];
    }
    if (json["tableName"] is String) {
      tableName = json["tableName"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["totalKots"] is num) {
      totalKots = (json["totalKots"] as num).toInt();
    }
    if (json["kots"] is List) {
      kots = (json["kots"] as List)
          .map((e) => TableKotDetail.fromJson(e))
          .toList();
    }
  }
}

class TableKotDetail {
  int? kotId;
  String? kotNo;
  String? tableNo;
  String? tableName;
  String? status;
  String? kotNote;
  String? customerName;
  int? orderTypeId;
  String? orderTypeName;
  String? waiterName;
  String? createdAt;
  int? minutesElapsed;
  double? subtotal;
  double? tax;
  double? total;
  String? kotType;
  String? paymentStatus;
  String? paymentMethod;
  bool? generateBillStatus;
  String? billNo;
  String? invoiceNumber;
  String? invoiceStatus;
  String? mergedKot;
  List<TableKotItem>? items;

  TableKotDetail({
    this.kotId,
    this.kotNo,
    this.tableNo,
    this.tableName,
    this.status,
    this.kotNote,
    this.customerName,
    this.orderTypeId,
    this.orderTypeName,
    this.waiterName,
    this.createdAt,
    this.minutesElapsed,
    this.subtotal,
    this.tax,
    this.total,
    this.kotType,
    this.paymentStatus,
    this.paymentMethod,
    this.generateBillStatus,
    this.billNo,
    this.invoiceNumber,
    this.invoiceStatus,
    this.mergedKot,
    this.items,
  });

  TableKotDetail.fromJson(Map<String, dynamic> json) {
    if (json["kotId"] is num) {
      kotId = (json["kotId"] as num).toInt();
    }
    if (json["kotNo"] is String) {
      kotNo = json["kotNo"];
    }
    if (json["tableNo"] is String) {
      tableNo = json["tableNo"];
    }
    if (json["tableName"] is String) {
      tableName = json["tableName"];
    }
    if (json["status"] is String) {
      status = json["status"];
    }
    if (json["kotNote"] is String) {
      kotNote = json["kotNote"];
    }
    if (json["customerName"] is String) {
      customerName = json["customerName"];
    }
    if (json["orderTypeId"] is num) {
      orderTypeId = (json["orderTypeId"] as num).toInt();
    }
    if (json["orderTypeName"] is String) {
      orderTypeName = json["orderTypeName"];
    }
    if (json["waiterName"] is String) {
      waiterName = json["waiterName"];
    }
    if (json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
    if (json["minutesElapsed"] is num) {
      minutesElapsed = (json["minutesElapsed"] as num).toInt();
    }
    if (json["subtotal"] is num) {
      subtotal = (json["subtotal"] as num).toDouble();
    }
    if (json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if (json["total"] is num) {
      total = (json["total"] as num).toDouble();
    }
    if (json["kotType"] is String) {
      kotType = json["kotType"];
    }
    if (json["paymentStatus"] is String) {
      paymentStatus = json["paymentStatus"];
    }
    if (json["paymentMethod"] is String) {
      paymentMethod = json["paymentMethod"];
    }
    if (json["generateBillStatus"] is bool) {
      generateBillStatus = json["generateBillStatus"];
    }
    if (json["billNo"] is String) {
      billNo = json["billNo"];
    }
    if (json["invoiceNumber"] is String) {
      invoiceNumber = json["invoiceNumber"];
    }
    if (json["invoiceStatus"] is String) {
      invoiceStatus = json["invoiceStatus"];
    }
    if (json["mergedKot"] is String) {
      mergedKot = json["mergedKot"];
    }
    if (json["items"] is List) {
      items = (json["items"] as List)
          .map((e) => TableKotItem.fromJson(e))
          .toList();
    }
  }
}

class TableKotItem {
  int? kotItemId;
  int? itemId;
  int? categoryId;
  String? kotbatch;
  String? itemName;
  int? quantity;
  double? mrp;
  double? rate;
  double? discountPercent;
  double? taxPercent;
  double? tax;
  double? amount;
  String? variantName;
  String? note;
  String? status;
  String? createdAt;

  TableKotItem({
    this.kotItemId,
    this.itemId,
    this.categoryId,
    this.kotbatch,
    this.itemName,
    this.quantity,
    this.mrp,
    this.rate,
    this.discountPercent,
    this.taxPercent,
    this.tax,
    this.amount,
    this.variantName,
    this.note,
    this.status,
    this.createdAt,
  });

  TableKotItem.fromJson(Map<String, dynamic> json) {
    if (json["kotItemId"] is num) {
      kotItemId = (json["kotItemId"] as num).toInt();
    }
    if (json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if (json["categoryId"] is num) {
      categoryId = (json["categoryId"] as num).toInt();
    }
    if (json["kotbatch"] is String) {
      kotbatch = json["kotbatch"];
    }
    if (json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if (json["quantity"] is num) {
      quantity = (json["quantity"] as num).toInt();
    }
    if (json["mrp"] is num) {
      mrp = (json["mrp"] as num).toDouble();
    }
    if (json["rate"] is num) {
      rate = (json["rate"] as num).toDouble();
    }
    if (json["discountPercent"] is num) {
      discountPercent = (json["discountPercent"] as num).toDouble();
    }
    if (json["taxPercent"] is num) {
      taxPercent = (json["taxPercent"] as num).toDouble();
    }
    if (json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if (json["amount"] is num) {
      amount = (json["amount"] as num).toDouble();
    }
    if (json["variantName"] is String) {
      variantName = json["variantName"];
    }
    if (json["note"] is String) {
      note = json["note"];
    }
    if (json["status"] is String) {
      status = json["status"];
    }
    if (json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
  }
}
