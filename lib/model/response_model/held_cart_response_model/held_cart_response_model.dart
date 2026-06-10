class HeldCartResponseModel {
  int? id;
  int? customerId;
  String? customerName;
  String? customerPhone;
  int? branchId;
  String? branchName;
  String? reference;
  String? notes;
  String? paymentMethod;
  String? heldByUserId;
  String? heldByUserName;
  String? createdAt;
  String? expiresAt;
  double? totalAmount;
  int? itemCount;
  List<HeldCartItemModel>? items;

  HeldCartResponseModel({
    this.id,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.branchId,
    this.branchName,
    this.reference,
    this.notes,
    this.paymentMethod,
    this.heldByUserId,
    this.heldByUserName,
    this.createdAt,
    this.expiresAt,
    this.totalAmount,
    this.itemCount,
    this.items,
  });

  HeldCartResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is int) id = json["id"];
    if (json["customerId"] is int) customerId = json["customerId"];
    if (json["customerName"] is String) customerName = json["customerName"];
    if (json["customerPhone"] is String) customerPhone = json["customerPhone"];
    if (json["branchId"] is int) branchId = json["branchId"];
    if (json["branchName"] is String) branchName = json["branchName"];
    if (json["reference"] is String) reference = json["reference"];
    if (json["notes"] is String) notes = json["notes"];
    if (json["paymentMethod"] is String) paymentMethod = json["paymentMethod"];
    if (json["heldByUserId"] is String) heldByUserId = json["heldByUserId"];
    if (json["heldByUserName"] is String) heldByUserName = json["heldByUserName"];
    if (json["createdAt"] is String) createdAt = json["createdAt"];
    if (json["expiresAt"] is String) expiresAt = json["expiresAt"];
    if (json["totalAmount"] is num) {
      totalAmount = (json["totalAmount"] as num).toDouble();
    }
    if (json["itemCount"] is int) itemCount = json["itemCount"];
    if (json["items"] is List) {
      items = (json["items"] as List)
          .map((item) => HeldCartItemModel.fromJson(item))
          .toList();
      itemCount ??= items!.length;
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["customerId"] = customerId;
    data["customerName"] = customerName;
    data["customerPhone"] = customerPhone;
    data["branchId"] = branchId;
    data["branchName"] = branchName;
    data["reference"] = reference;
    data["notes"] = notes;
    data["paymentMethod"] = paymentMethod;
    data["heldByUserId"] = heldByUserId;
    data["heldByUserName"] = heldByUserName;
    data["createdAt"] = createdAt;
    data["expiresAt"] = expiresAt;
    data["totalAmount"] = totalAmount;
    data["itemCount"] = itemCount;
    data["items"] = items?.map((item) => item.toJson()).toList();
    return data;
  }
}

class HeldCartItemModel {
  int? id;
  int? itemId;
  String? itemName;
  String? itemCode;
  int? variantId;
  String? variantName;
  double? quantity;
  double? rate;
  double? discountPercent;
  double? tax;
  double? amount;
  String? gstType;
  double? multiplier;
  double? currentStock;
  bool? isAvailable;

  HeldCartItemModel({
    this.id,
    this.itemId,
    this.itemName,
    this.itemCode,
    this.variantId,
    this.variantName,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.multiplier,
    this.currentStock,
    this.isAvailable,
  });

  HeldCartItemModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is int) id = json["id"];
    if (json["itemId"] is int) itemId = json["itemId"];
    if (json["itemName"] is String) itemName = json["itemName"];
    if (json["itemCode"] is String) itemCode = json["itemCode"];
    if (json["variantId"] is int) variantId = json["variantId"];
    if (json["variantName"] is String) variantName = json["variantName"];
    if (json["quantity"] is num) quantity = (json["quantity"] as num).toDouble();
    if (json["rate"] is num) rate = (json["rate"] as num).toDouble();
    if (json["discountPercent"] is num) discountPercent = (json["discountPercent"] as num).toDouble();
    if (json["tax"] is num) tax = (json["tax"] as num).toDouble();
    if (json["amount"] is num) amount = (json["amount"] as num).toDouble();
    if (json["gstType"] is String) gstType = json["gstType"];
    if (json["multiplier"] is num) multiplier = (json["multiplier"] as num).toDouble();
    if (json["currentStock"] is num) currentStock = (json["currentStock"] as num).toDouble();
    if (json["isAvailable"] is bool) isAvailable = json["isAvailable"];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["itemId"] = itemId;
    data["itemName"] = itemName;
    data["itemCode"] = itemCode;
    data["variantId"] = variantId;
    data["variantName"] = variantName;
    data["quantity"] = quantity;
    data["rate"] = rate;
    data["discountPercent"] = discountPercent;
    data["tax"] = tax;
    data["amount"] = amount;
    data["gstType"] = gstType;
    data["multiplier"] = multiplier;
    data["currentStock"] = currentStock;
    data["isAvailable"] = isAvailable;
    return data;
  }
}
