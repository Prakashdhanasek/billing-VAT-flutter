class RentalReturnDetail {
  final int? id;
  final String? referenceNo;
  final int? customerId;
  final String? customerName;
  final int? branchId;
  final String? billDate;
  final String? returnDate;
  final String? returnTime;
  final double? discountAmount;
  final double? balanceDue;
  final double? excessAmount;
  final String? excessAmountVoucher;
  final double? voucherAmount;
  final double? advancePaymentAmount;
  final String? advancePaymentMethod;
  final List<RentalPaymentDetail>? advancePaymentDetails;
  final String? paymentMethod;
  final List<RentalPaymentDetail>? paymentDetails;
  final double? subtotal;
  final double? tax;
  final double? total;
  final String? taxType;
  final String? saleType;
  final String? status;
  final String? invoice;
  final List<RentalReturnItem>? items;

  RentalReturnDetail({
    this.id,
    this.referenceNo,
    this.customerId,
    this.customerName,
    this.branchId,
    this.billDate,
    this.returnDate,
    this.returnTime,
    this.discountAmount,
    this.balanceDue,
    this.excessAmount,
    this.excessAmountVoucher,
    this.voucherAmount,
    this.advancePaymentAmount,
    this.advancePaymentMethod,
    this.advancePaymentDetails,
    this.paymentMethod,
    this.paymentDetails,
    this.subtotal,
    this.tax,
    this.total,
    this.taxType,
    this.saleType,
    this.status,
    this.invoice,
    this.items,
  });

  factory RentalReturnDetail.fromJson(Map<String, dynamic> json) {
    return RentalReturnDetail(
      id: json['id'] as int?,
      referenceNo: json['referenceNo'] as String?,
      customerId: json['customerId'] as int?,
      customerName: json['customerName'] as String?,
      branchId: json['branchId'] as int?,
      billDate: json['billDate'] as String?,
      returnDate: json['returnDate'] as String?,
      returnTime: json['returnTime'] as String?,
      discountAmount: (json['discountAmount'] as num?)?.toDouble(),
      balanceDue: (json['balanceDue'] as num?)?.toDouble(),
      excessAmount: (json['excessAmount'] as num?)?.toDouble(),
      excessAmountVoucher: json['excessAmountVoucher'] as String?,
      voucherAmount: (json['voucherAmount'] as num?)?.toDouble(),
      advancePaymentAmount: (json['advancePaymentAmount'] as num?)?.toDouble(),
      advancePaymentMethod: json['advancePaymentMethod'] as String?,
      advancePaymentDetails: json['advancePaymentDetails'] != null
          ? (json['advancePaymentDetails'] as List)
              .map((e) => RentalPaymentDetail.fromJson(e))
              .toList()
          : null,
      paymentMethod: json['paymentMethod'] as String?,
      paymentDetails: json['paymentDetails'] != null
          ? (json['paymentDetails'] as List)
              .map((e) => RentalPaymentDetail.fromJson(e))
              .toList()
          : null,
      subtotal: (json['subtotal'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble(),
      taxType: json['taxType'] as String?,
      saleType: json['saleType'] as String?,
      status: json['status'] as String?,
      invoice: json['invoice'] as String?,
      items: json['items'] != null
          ? (json['items'] as List)
              .map((e) => RentalReturnItem.fromJson(e))
              .toList()
          : null,
    );
  }
}

class RentalReturnItem {
  final int? itemId;
  final String? itemName;
  final int? quantity;
  final double? rate;
  final double? discountPercent;
  final double? tax;
  final double? amount;
  final String? gstType;
  final int? variantId;
  final int? multiplier;
  final List<String>? serialNumbers;
  final String? sacCode;
  final String? unit;

  RentalReturnItem({
    this.itemId,
    this.itemName,
    this.quantity,
    this.rate,
    this.discountPercent,
    this.tax,
    this.amount,
    this.gstType,
    this.variantId,
    this.multiplier,
    this.serialNumbers,
    this.sacCode,
    this.unit,
  });

  factory RentalReturnItem.fromJson(Map<String, dynamic> json) {
    return RentalReturnItem(
      itemId: json['itemId'] as int?,
      itemName: json['itemName'] as String?,
      quantity: json['quantity'] as int?,
      rate: (json['rate'] as num?)?.toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      amount: (json['amount'] as num?)?.toDouble(),
      gstType: json['gstType'] as String?,
      variantId: json['variantId'] as int?,
      multiplier: json['multiplier'] as int?,
      serialNumbers: json['serialNumbers'] != null
          ? List<String>.from(json['serialNumbers'])
          : null,
      sacCode: json['sacCode'] as String?,
      unit: json['unit'] as String?,
    );
  }
}

class RentalPaymentDetail {
  final String? paymentMethod;
  final double? amount;

  RentalPaymentDetail({this.paymentMethod, this.amount});

  factory RentalPaymentDetail.fromJson(Map<String, dynamic> json) {
    return RentalPaymentDetail(
      paymentMethod: json['paymentMethod'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
    );
  }
}
