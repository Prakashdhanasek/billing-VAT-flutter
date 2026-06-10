class GeneratedBillsResponseModel {
  int? branchId;
  int? totalBills;
  List<GeneratedBill>? bills;

  GeneratedBillsResponseModel({
    this.branchId,
    this.totalBills,
    this.bills,
  });

  factory GeneratedBillsResponseModel.fromJson(Map<String, dynamic> json) =>
      GeneratedBillsResponseModel(
        branchId: json["branchId"],
        totalBills: json["totalBills"],
        bills: json["bills"] == null
            ? null
            : List<GeneratedBill>.from(
                json["bills"].map((x) => GeneratedBill.fromJson(x)),
              ),
      );

  Map<String, dynamic> toJson() => {
        "branchId": branchId,
        "totalBills": totalBills,
        "bills": bills == null
            ? null
            : List<dynamic>.from(bills!.map((x) => x.toJson())),
      };
}

class GeneratedBill {
  int? kotId;
  String? kotNo;
  String? tableNo;
  String? tableName;
  String? status;
  String? kotNote;
  int? customerId;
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
  String? invoiceNumber;
  bool isQuickBill;
  bool isDelivery;
  int? salesHeaderId;
  int? branchId;
  List<GeneratedBillItem>? items;

  GeneratedBill({
    this.kotId,
    this.kotNo,
    this.tableNo,
    this.tableName,
    this.status,
    this.kotNote,
    this.customerId,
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
    this.invoiceNumber,
    this.isQuickBill = false,
    this.isDelivery = false,
    this.salesHeaderId,
    this.branchId,
    this.items,
  });

  factory GeneratedBill.fromJson(Map<String, dynamic> json) => GeneratedBill(
        kotId: json["kotId"],
        kotNo: json["kotNo"],
        tableNo: json["tableNo"],
        tableName: json["tableName"],
        status: json["status"],
        kotNote: json["kotNote"],
        customerId: (json["customerId"] is num) ? (json["customerId"] as num).toInt() : null,
        customerName: json["customerName"],
        orderTypeId: json["orderTypeId"],
        orderTypeName: json["orderTypeName"],
        waiterName: json["waiterName"],
        createdAt: json["createdAt"],
        minutesElapsed: json["minutesElapsed"],
        subtotal: (json["subtotal"] is num)
            ? (json["subtotal"] as num).toDouble()
            : null,
        tax: (json["tax"] is num) ? (json["tax"] as num).toDouble() : null,
        total:
            (json["total"] is num) ? (json["total"] as num).toDouble() : null,
        kotType: json["kotType"],
        paymentStatus: json["paymentStatus"],
        paymentMethod: json["paymentMethod"],
        generateBillStatus: json["generateBillStatus"],
        invoiceNumber: json["invoiceNumber"],
        isQuickBill: json["isQuickBill"] == true,
        isDelivery: json["isDelivery"] == true,
        branchId: (json["branchId"] is num) ? (json["branchId"] as num).toInt() : null,
        items: json["items"] == null
            ? null
            : List<GeneratedBillItem>.from(
                json["items"].map((x) => GeneratedBillItem.fromJson(x)),
              ),
      );

  Map<String, dynamic> toJson() => {
        "kotId": kotId,
        "kotNo": kotNo,
        "tableNo": tableNo,
        "tableName": tableName,
        "status": status,
        "kotNote": kotNote,
        "customerId": customerId,
        "customerName": customerName,
        "orderTypeId": orderTypeId,
        "orderTypeName": orderTypeName,
        "waiterName": waiterName,
        "createdAt": createdAt,
        "minutesElapsed": minutesElapsed,
        "subtotal": subtotal,
        "tax": tax,
        "total": total,
        "kotType": kotType,
        "paymentStatus": paymentStatus,
        "paymentMethod": paymentMethod,
        "generateBillStatus": generateBillStatus,
        "invoiceNumber": invoiceNumber,
        "items": items == null
            ? null
            : List<dynamic>.from(items!.map((x) => x.toJson())),
      };
}

class GeneratedBillItem {
  int? kotItemId;
  int? itemId;
  String? kotbatch;
  String? itemName;
  double? quantity;
  double? rate;
  double? discountPercent;
  double? taxPercent;
  double? tax;
  double? amount;
  String? variantName;
  String? note;
  String? status;

  GeneratedBillItem({
    this.kotItemId,
    this.itemId,
    this.kotbatch,
    this.itemName,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.taxPercent,
    this.tax,
    this.amount,
    this.variantName,
    this.note,
    this.status,
  });

  factory GeneratedBillItem.fromJson(Map<String, dynamic> json) =>
      GeneratedBillItem(
        kotItemId: json["kotItemId"],
        itemId: json["itemId"],
        kotbatch: json["kotbatch"],
        itemName: json["itemName"],
        quantity: (json["quantity"] is num)
            ? (json["quantity"] as num).toDouble()
            : null,
        rate: (json["rate"] is num) ? (json["rate"] as num).toDouble() : null,
        discountPercent: (json["discountPercent"] is num)
            ? (json["discountPercent"] as num).toDouble()
            : null,
        taxPercent: (json["taxPercent"] is num)
            ? (json["taxPercent"] as num).toDouble()
            : null,
        tax: (json["tax"] is num) ? (json["tax"] as num).toDouble() : null,
        amount: (json["amount"] is num)
            ? (json["amount"] as num).toDouble()
            : null,
        variantName: json["variantName"],
        note: json["note"],
        status: json["status"],
      );

  Map<String, dynamic> toJson() => {
        "kotItemId": kotItemId,
        "itemId": itemId,
        "kotbatch": kotbatch,
        "itemName": itemName,
        "quantity": quantity,
        "rate": rate,
        "discountPercent": discountPercent,
        "taxPercent": taxPercent,
        "tax": tax,
        "amount": amount,
        "variantName": variantName,
        "note": note,
        "status": status,
      };
}
