class HoldSaleRequestModel {
  int? customerId;
  int? branchId;
  String? reference;
  String? notes;
  String? paymentMethod;
  List<HoldSaleItem>? items;

  HoldSaleRequestModel({
    this.customerId,
    this.branchId,
    this.reference,
    this.notes,
    this.paymentMethod,
    this.items,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'customerId': customerId ?? 0,
      'branchId': branchId ?? 0,
      'paymentMethod': paymentMethod,
      'items': items?.map((item) => item.toJson()).toList(),
    };
    if (reference != null) data['reference'] = reference;
    if (notes != null) data['notes'] = notes;
    return data;
  }
}

class HoldSaleItem {
  int? itemId;
  double? quantity;
  double? rate;
  double? discountPercent;
  double? tax;
  double? amount;
  String? gstType;
  int? variantId;
  double? multiplier;

  HoldSaleItem({
    this.itemId,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.variantId,
    this.multiplier,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'itemId': itemId,
      'quantity': quantity,
      'rate': rate,
      'discountPercent': discountPercent,
      'tax': tax,
      'amount': amount,
      'gstType': gstType,
      'multiplier': multiplier ?? 1.0,
    };
    if (variantId != null) data['variantId'] = variantId;
    return data;
  }
}
