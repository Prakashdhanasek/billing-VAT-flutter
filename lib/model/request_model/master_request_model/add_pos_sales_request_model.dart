class AddPosSalesRequestModel {
  int? customerId;
  int? branchId;
  String? taxType;
  List<ItemDetail>? items;
  String? paymentMethod;
  List<PaymentDetail>? paymentDetails;
  double? subtotal;
  double? tax;
  double? total;
  double? cashGiven;
  String? billDate;
  double? invoiceDiscountPercent;
  int? quotationId;
  String? saleType;
  String? status;
  double? advancepaymentAmount;
  String? advancepaymentMethod;
  List<PaymentDetail>? advancepaymentDetails;
  String? returnDate;

  AddPosSalesRequestModel({
    this.customerId,
    this.branchId,
    this.taxType,
    this.items,
    this.paymentMethod,
    this.paymentDetails,
    this.subtotal,
    this.tax,
    this.total,
    this.cashGiven,
    this.billDate,
    this.invoiceDiscountPercent,
    this.quotationId,
    this.saleType,
    this.status,
    this.advancepaymentAmount,
    this.advancepaymentMethod,
    this.advancepaymentDetails,
    this.returnDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'branchId': branchId,
      'taxType': taxType,
      'items': items?.map((item) => item.toJson()).toList(),
      'paymentMethod': paymentMethod,
      'paymentDetails': paymentDetails?.map((pd) => pd.toJson()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'cashGiven': cashGiven ?? 0.0, // Use 0 if null
      'billDate': billDate,
      'invoiceDiscountPercent': invoiceDiscountPercent ?? 0.0,
      if (quotationId != null) 'quotationId': quotationId,
      if (saleType != null) 'saleType': saleType,
      if (status != null) 'status': status,
      if (advancepaymentAmount != null) 'advancepaymentAmount': advancepaymentAmount,
      if (advancepaymentMethod != null) 'advancepaymentMethod': advancepaymentMethod,
      if (advancepaymentDetails != null) 'advancepaymentDetails': advancepaymentDetails!.map((pd) => pd.toJson()).toList(),
      'returnDate': returnDate,
    };
  }

  factory AddPosSalesRequestModel.fromJson(Map<String, dynamic> json) {
    return AddPosSalesRequestModel(
      customerId: json['customerId'] as int?,
      branchId: json['branchId'] as int?,
      taxType: json['taxType'] as String?,
      items: (json['items'] as List<dynamic>?)
          ?.map((item) => ItemDetail.fromJson(item as Map<String, dynamic>))
          .toList(),
      paymentMethod: json['paymentMethod'] as String?,
      paymentDetails: (json['paymentDetails'] as List<dynamic>?)
          ?.map((pd) => PaymentDetail.fromJson(pd as Map<String, dynamic>))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble(),
      cashGiven: (json['cashGiven'] as num?)?.toDouble(),
      billDate: json['billDate'] as String?,
      invoiceDiscountPercent: (json['invoiceDiscountPercent'] as num?)
          ?.toDouble(),
      quotationId: (json['quotationId'] as num?)?.toInt(),
      saleType: json['saleType'] as String?,
      status: json['status'] as String?,
      advancepaymentAmount: (json['advancepaymentAmount'] as num?)?.toDouble(),
      advancepaymentMethod: json['advancepaymentMethod'] as String?,
      advancepaymentDetails: (json['advancepaymentDetails'] as List<dynamic>?)
          ?.map((pd) => PaymentDetail.fromJson(pd as Map<String, dynamic>))
          .toList(),
      returnDate: json['returnDate'] as String?,
    );
  }
}

class ItemDetail {
  int? itemId;
  int? variantId; // Variant ID for variant items
  double? quantity;
  double? rate;
  double? discountPercent;
  double? tax;
  double? amount;
  String? gstType;
  double?
  multiplier; // Multiplier for Qty variants (for stock deduction calculation)
  List<String>? serialNumbers; // Serial numbers for serial-tracked sale items

  ItemDetail({
    this.itemId,
    this.variantId,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.multiplier,
    this.serialNumbers,
  });

  Map<String, dynamic> toJson() {
    final map = {
      'itemId': itemId,
      'quantity': quantity,
      'rate': rate,
      'discountPercent': discountPercent,
      'tax': tax,
      'amount': amount,
      'gstType': gstType,
    };
    // Only include variantId if it's not null (for variant items)
    if (variantId != null) {
      map['variantId'] = variantId;
    }
    // Only include multiplier if it's not null (for Qty variants)
    if (multiplier != null) {
      map['multiplier'] = multiplier;
    }
    if (serialNumbers != null && serialNumbers!.isNotEmpty) {
      map['serialNumbers'] = serialNumbers;
    }
    return map;
  }

  factory ItemDetail.fromJson(Map<String, dynamic> json) {
    return ItemDetail(
      itemId: json['itemId'] as int?,
      variantId: json['variantId'] as int?,
      quantity: (json['quantity'] as num?)?.toDouble(),
      rate: (json['rate'] as num?)?.toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      amount: (json['amount'] as num?)?.toDouble(),
      gstType: json['gstType'] as String?,
      multiplier: (json['multiplier'] as num?)?.toDouble(),
      serialNumbers: (json['serialNumbers'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
    );
  }
}

class PaymentDetail {
  String? paymentMethod;
  double? amount;

  PaymentDetail({this.paymentMethod, this.amount});

  Map<String, dynamic> toJson() {
    return {'paymentMethod': paymentMethod, 'amount': amount};
  }

  factory PaymentDetail.fromJson(Map<String, dynamic> json) {
    return PaymentDetail(
      paymentMethod: json['paymentMethod'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
    );
  }
}
