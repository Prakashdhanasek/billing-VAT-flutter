class TakeawayOrderResponseModel {
  int? id;
  String? kotNo;
  int? branchId;
  int? customerId;
  String? customerName;
  int? orderTypeId;
  String? orderTypeName;
  String? kotNote;
  String? taxType;
  double? subtotal;
  double? tax;
  double? total;
  double? invoiceDiscountPercent;
  double? discount;
  String? paymentMethod;
  String? paymentStatus;
  double? cashGiven;
  double? balanceGiven;
  int? salesHeaderId;
  String? invoiceNumber;
  String? billDates;
  String? takeawayStatus;
  String? deliveryStatus;
  String? createdAt;
  bool? generateBillStatus;
  List<TakeawayOrderItem>? items;

  TakeawayOrderResponseModel({
    this.id,
    this.kotNo,
    this.branchId,
    this.customerId,
    this.customerName,
    this.orderTypeId,
    this.orderTypeName,
    this.kotNote,
    this.taxType,
    this.subtotal,
    this.tax,
    this.total,
    this.invoiceDiscountPercent,
    this.discount,
    this.paymentMethod,
    this.paymentStatus,
    this.cashGiven,
    this.balanceGiven,
    this.salesHeaderId,
    this.invoiceNumber,
    this.billDates,
    this.takeawayStatus,
    this.deliveryStatus,
    this.createdAt,
    this.generateBillStatus,
    this.items,
  });

  TakeawayOrderResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) id = (json["id"] as num).toInt();
    if (json["kotNo"] is String) kotNo = json["kotNo"];
    if (json["branchId"] is num) branchId = (json["branchId"] as num).toInt();
    if (json["customerId"] is num) customerId = (json["customerId"] as num).toInt();
    if (json["customerName"] is String) customerName = json["customerName"];
    if (json["orderTypeId"] is num) orderTypeId = (json["orderTypeId"] as num).toInt();
    if (json["orderTypeName"] is String) orderTypeName = json["orderTypeName"];
    if (json["kotNote"] is String) kotNote = json["kotNote"];
    if (json["taxType"] is String) taxType = json["taxType"];
    if (json["subtotal"] is num) subtotal = (json["subtotal"] as num).toDouble();
    if (json["tax"] is num) tax = (json["tax"] as num).toDouble();
    if (json["total"] is num) total = (json["total"] as num).toDouble();
    if (json["invoiceDiscountPercent"] is num) invoiceDiscountPercent = (json["invoiceDiscountPercent"] as num).toDouble();
    if (json["discount"] is num) discount = (json["discount"] as num).toDouble();
    if (json["paymentMethod"] is String) paymentMethod = json["paymentMethod"];
    if (json["paymentStatus"] is String) paymentStatus = json["paymentStatus"];
    if (json["cashGiven"] is num) cashGiven = (json["cashGiven"] as num).toDouble();
    if (json["balanceGiven"] is num) balanceGiven = (json["balanceGiven"] as num).toDouble();
    if (json["salesHeaderId"] is num) salesHeaderId = (json["salesHeaderId"] as num).toInt();
    if (json["invoiceNumber"] is String) invoiceNumber = json["invoiceNumber"];
    if (json["billDates"] is String) billDates = json["billDates"];
    if (json["takeawayStatus"] is String) takeawayStatus = json["takeawayStatus"];
    if (json["deliveryStatus"] is String) deliveryStatus = json["deliveryStatus"];
    if (json["createdAt"] is String) createdAt = json["createdAt"];
    if (json["generateBillStatus"] is bool) generateBillStatus = json["generateBillStatus"];
    if (json["items"] is List) {
      items = (json["items"] as List)
          .map((e) => TakeawayOrderItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kotNo': kotNo,
    'branchId': branchId,
    'customerId': customerId,
    'customerName': customerName,
    'orderTypeId': orderTypeId,
    'orderTypeName': orderTypeName,
    'kotNote': kotNote,
    'taxType': taxType,
    'subtotal': subtotal,
    'tax': tax,
    'total': total,
    'invoiceDiscountPercent': invoiceDiscountPercent,
    'discount': discount,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'cashGiven': cashGiven,
    'balanceGiven': balanceGiven,
    'salesHeaderId': salesHeaderId,
    'invoiceNumber': invoiceNumber,
    'billDates': billDates,
    'takeawayStatus': takeawayStatus,
    'deliveryStatus': deliveryStatus,
    'createdAt': createdAt,
    'generateBillStatus': generateBillStatus,
    'items': items?.map((e) => e.toJson()).toList(),
  };
}

class TakeawayOrderItem {
  int? id;
  int? itemId;
  String? kotBatch;
  String? itemName;
  int? categoryId;
  String? categoryName;
  int? quantity;
  double? rate;
  double? discountPercent;
  double? taxPercent;
  double? tax;
  double? amount;
  String? gstType;
  int? variantId;
  String? variantName;
  int? multiplier;
  String? note;
  String? status;

  TakeawayOrderItem({
    this.id,
    this.itemId,
    this.kotBatch,
    this.itemName,
    this.categoryId,
    this.categoryName,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.taxPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.variantId,
    this.variantName,
    this.multiplier,
    this.note,
    this.status,
  });

  TakeawayOrderItem.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) id = (json["id"] as num).toInt();
    if (json["itemId"] is num) itemId = (json["itemId"] as num).toInt();
    if (json["kotBatch"] is String) kotBatch = json["kotBatch"];
    if (json["itemName"] is String) itemName = json["itemName"];
    if (json["categoryId"] is num) categoryId = (json["categoryId"] as num).toInt();
    if (json["categoryName"] is String) categoryName = json["categoryName"];
    if (json["quantity"] is num) quantity = (json["quantity"] as num).toInt();
    if (json["rate"] is num) rate = (json["rate"] as num).toDouble();
    if (json["discountPercent"] is num) discountPercent = (json["discountPercent"] as num).toDouble();
    if (json["taxPercent"] is num) taxPercent = (json["taxPercent"] as num).toDouble();
    if (json["tax"] is num) tax = (json["tax"] as num).toDouble();
    if (json["amount"] is num) amount = (json["amount"] as num).toDouble();
    if (json["gstType"] is String) gstType = json["gstType"];
    if (json["variantId"] is num) variantId = (json["variantId"] as num).toInt();
    if (json["variantName"] is String) variantName = json["variantName"];
    if (json["multiplier"] is num) multiplier = (json["multiplier"] as num).toInt();
    if (json["note"] is String) note = json["note"];
    if (json["status"] is String) status = json["status"];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'itemId': itemId,
    'kotBatch': kotBatch,
    'itemName': itemName,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'quantity': quantity,
    'rate': rate,
    'discountPercent': discountPercent,
    'taxPercent': taxPercent,
    'tax': tax,
    'amount': amount,
    'gstType': gstType,
    'variantId': variantId,
    'variantName': variantName,
    'multiplier': multiplier,
    'note': note,
    'status': status,
  };
}
