class GenerateKotRequestModel {
  int? customerId;
  String? customerName;
  int? branchId;
  int? orderTypeId;
  List<String>? tableNo;
  List<KotItemDetail>? items;
  double? subtotal;
  double? tax;
  double? total;
  String? billDate;
  String? kotNote;

  GenerateKotRequestModel({
    this.customerId,
    this.customerName,
    this.branchId,
    this.orderTypeId,
    this.tableNo,
    this.items,
    this.subtotal,
    this.tax,
    this.total,
    this.billDate,
    this.kotNote,
  });

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'branchId': branchId,
      'orderTypeId': orderTypeId,
      'tableNo': tableNo,
      'items': items?.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'billDate': billDate,
      'kotNote': kotNote,
    };
  }
}

class QuickBillRequestModel {
  int? customerId;
  String? customerName;
  int? branchId;
  int? orderTypeId;
  List<String>? tableNo;
  List<KotItemDetail>? items;
  double? subtotal;
  double? tax;
  double? total;
  String? billDate;
  String? taxType;
  double? invoiceDiscountPercent;
  String? kotNote;
  String? paymentMethod;
  List<QuickBillPaymentDetail>? paymentDetails;
  double? cashGiven;

  QuickBillRequestModel({
    this.customerId,
    this.customerName,
    this.branchId,
    this.orderTypeId,
    this.tableNo,
    this.items,
    this.subtotal,
    this.tax,
    this.total,
    this.billDate,
    this.taxType,
    this.invoiceDiscountPercent,
    this.kotNote,
    this.paymentMethod,
    this.paymentDetails,
    this.cashGiven,
  });

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'branchId': branchId,
      'orderTypeId': orderTypeId,
      'tableNo': tableNo,
      'items': items?.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'billDate': billDate,
      'taxType': taxType,
      'invoiceDiscountPercent': invoiceDiscountPercent ?? 0.0,
      'kotNote': kotNote,
      'paymentMethod': paymentMethod,
      'paymentDetails': paymentDetails?.map((pd) => pd.toJson()).toList(),
      'cashGiven': cashGiven ?? 0.0,
    };
  }
}

class QuickBillPaymentDetail {
  String? paymentMethod;
  double? amount;

  QuickBillPaymentDetail({this.paymentMethod, this.amount});

  Map<String, dynamic> toJson() {
    return {'paymentMethod': paymentMethod, 'amount': amount};
  }
}

class KotItemDetail {
  int? itemId;
  int? quantity;
  double? rate;
  double? discountPercent;
  double? tax;
  double? amount;
  String? gstType;
  int? variantId;
  double? multiplier;
  String? note;

  KotItemDetail({
    this.itemId,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.variantId,
    this.multiplier,
    this.note,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'itemId': itemId,
      'quantity': quantity,
      'rate': rate,
      'discountPercent': discountPercent,
      'tax': tax,
      'amount': amount,
      'gstType': gstType,
      'note': note,
    };
    if (variantId != null) {
      map['variantId'] = variantId;
    }
    if (multiplier != null) {
      map['multiplier'] = multiplier;
    }
    return map;
  }
}
