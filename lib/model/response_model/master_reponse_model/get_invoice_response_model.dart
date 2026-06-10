class GetInvoiceResponseModel {
  int? id;
  int? customerId;
  String? customerName;
  String? customerPhone;
  String? billNo;
  String? billDates;
  int? branchId;
  String? branchName;
  String? paymentMethod;
  List<InvoicePaymentDetail>? paymentDetails;
  double? subtotal;
  double? tax;
  double? total;
  double? discount;
  double? invoiceDiscountPercent;
  String? taxType;
  double? cgstAmount;
  double? sgstAmount;
  double? igstAmount;
  double? cashGiven;
  double? balanceGiven;
  String? totalInWords;
  int? status;
  String? createdByUserId;
  String? createdByUserName;
  String? createdByUserEmail;
  double? totalSavings;
  String? logoPath;
  StoreDetails? storeDetails;
  String? barcodeData;
  String? qrCodeData;
  List<InvoiceItem>? items;

  GetInvoiceResponseModel({
    this.id,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.billNo,
    this.billDates,
    this.branchId,
    this.branchName,
    this.paymentMethod,
    this.paymentDetails,
    this.subtotal,
    this.tax,
    this.total,
    this.discount,
    this.invoiceDiscountPercent,
    this.taxType,
    this.cgstAmount,
    this.sgstAmount,
    this.igstAmount,
    this.cashGiven,
    this.balanceGiven,
    this.totalInWords,
    this.status,
    this.createdByUserId,
    this.createdByUserName,
    this.createdByUserEmail,
    this.totalSavings,
    this.logoPath,
    this.storeDetails,
    this.barcodeData,
    this.qrCodeData,
    this.items,
  });

  factory GetInvoiceResponseModel.fromJson(Map<String, dynamic> json) {
    return GetInvoiceResponseModel(
      id: json['id'] as int?,
      customerId: json['customerId'] as int?,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      billNo: json['billNo'] as String?,
      billDates: json['billDates'] as String?,
      branchId: json['branchId'] as int?,
      branchName: json['branchName'] as String?,
      paymentMethod: (json['paymentMethod'] as String?)?.trim(),
      paymentDetails: (json['paymentDetails'] as List<dynamic>?)
          ?.map((e) => InvoicePaymentDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      total: (json['total'] as num?)?.toDouble(),
      discount: (json['discount'] as num?)?.toDouble(),
      invoiceDiscountPercent: (json['invoiceDiscountPercent'] as num?)
          ?.toDouble(),
      taxType: json['taxType'] as String?,
      cgstAmount: (json['cgstAmount'] as num?)?.toDouble(),
      sgstAmount: (json['sgstAmount'] as num?)?.toDouble(),
      igstAmount: (json['igstAmount'] as num?)?.toDouble(),
      cashGiven: (json['cashGiven'] as num?)?.toDouble(),
      balanceGiven: (json['balanceGiven'] as num?)?.toDouble(),
      totalInWords: json['totalInWords'] as String?,
      status: json['status'] as int?,
      createdByUserId: json['createdByUserId'] as String?,
      createdByUserName: json['createdByUserName'] as String?,
      createdByUserEmail: json['createdByUserEmail'] as String?,
      totalSavings: (json['totalSavings'] as num?)?.toDouble(),
      logoPath: (json['logoPath'] as String?) ?? (json['logo'] as String?),
      storeDetails: json['storeDetails'] != null
          ? StoreDetails.fromJson(json['storeDetails'] as Map<String, dynamic>)
          : null,
      barcodeData: json['barcodeData'] as String?,
      qrCodeData: json['qrCodeData'] as String?,
      items: (json['items'] as List<dynamic>?)
          ?.map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'billNo': billNo,
      'billDates': billDates,
      'branchId': branchId,
      'branchName': branchName,
      'paymentMethod': paymentMethod,
      'paymentDetails': paymentDetails?.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'discount': discount,
      'invoiceDiscountPercent': invoiceDiscountPercent,
      'taxType': taxType,
      'cgstAmount': cgstAmount,
      'sgstAmount': sgstAmount,
      'igstAmount': igstAmount,
      'cashGiven': cashGiven,
      'balanceGiven': balanceGiven,
      'totalInWords': totalInWords,
      'status': status,
      'createdByUserId': createdByUserId,
      'createdByUserName': createdByUserName,
      'createdByUserEmail': createdByUserEmail,
      'totalSavings': totalSavings,
      'logoPath': logoPath,
      'storeDetails': storeDetails?.toJson(),
      'barcodeData': barcodeData,
      'qrCodeData': qrCodeData,
      'items': items?.map((e) => e.toJson()).toList(),
    };
  }

  static List<GetInvoiceResponseModel> fromJsonList(List<dynamic> jsonList) {
    return jsonList
        .map(
          (json) =>
              GetInvoiceResponseModel.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }
}

class InvoiceItem {
  int? itemId;
  String? itemName;
  String? regionalName;
  bool? salesInclusive;
  String? hsnCode;
  double? quantity;
  double? returnedQuantity;
  double? mrp;
  double? rate;
  double? savings;
  // Legacy: some API versions send discount as an amount (per unit or per line)
  double? discount;
  // New API: sends discount as percentage
  double? discountPercent;
  // New API: sends tax as percentage
  double? taxPercent;
  double? tax;
  double? amount;
  // Variant fields
  int? variantId;
  double? multiplier;
  String? variantName;
  List<String>? serialNumbers;
  List<String>? remainingSerialNumbers;

  InvoiceItem({
    this.itemId,
    this.itemName,
    this.regionalName,
    this.salesInclusive,
    this.hsnCode,
    this.quantity,
    this.returnedQuantity,
    this.mrp,
    this.rate,
    this.savings,
    this.discount,
    this.discountPercent,
    this.taxPercent,
    this.tax,
    this.amount,
    this.variantId,
    this.multiplier,
    this.variantName,
    this.serialNumbers,
    this.remainingSerialNumbers,
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      itemId: json['itemId'] as int?,
      itemName: json['itemName'] as String?,
      regionalName: json['regionalName'] as String?,
      salesInclusive: json['salesInclusive'] as bool?,
      hsnCode: json['hsnCode'] as String?,
      quantity: (json['quantity'] as num?)?.toDouble(),
      returnedQuantity: (json['returnedQuantity'] as num?)?.toDouble(),
      mrp: (json['mrp'] as num?)?.toDouble(),
      rate: (json['rate'] as num?)?.toDouble(),
      savings: (json['savings'] as num?)?.toDouble(),
      discount: (json['discount'] as num?)?.toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toDouble(),
      taxPercent: (json['taxPercent'] as num?)?.toDouble(),
      tax: (json['tax'] as num?)?.toDouble(),
      amount: (json['amount'] as num?)?.toDouble(),
      variantId: json['variantId'] as int?,
      multiplier: (json['multiplier'] as num?)?.toDouble(),
      variantName: json['variantName'] as String?,
        serialNumbers: (json['serialNumbers'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
        remainingSerialNumbers: (json['remainingSerialNumbers'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'regionalName': regionalName,
      'salesInclusive': salesInclusive,
      'hsnCode': hsnCode,
      'quantity': quantity,
      'returnedQuantity': returnedQuantity,
      'mrp': mrp,
      'rate': rate,
      'savings': savings,
      'discount': discount,
      'discountPercent': discountPercent,
      'taxPercent': taxPercent,
      'tax': tax,
      'amount': amount,
      'variantId': variantId,
      'multiplier': multiplier,
      'variantName': variantName,
      'serialNumbers': serialNumbers,
      'remainingSerialNumbers': remainingSerialNumbers,
    };
  }
}

class StoreDetails {
  String? storeName;
  String? logo;
  String? address;
  String? city;
  String? phone;
  String? email;
  String? gstin;
  String? upiId;
  String? bankAccountNumber;

  StoreDetails({
    this.storeName,
    this.logo,
    this.address,
    this.city,
    this.phone,
    this.email,
    this.gstin,
    this.upiId,
    this.bankAccountNumber,
  });

  factory StoreDetails.fromJson(Map<String, dynamic> json) {
    return StoreDetails(
      storeName: json['storeName'] as String?,
      logo: json['logo'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      gstin: json['gstin'] as String?,
      upiId: json['upiId'] as String?,
      bankAccountNumber: json['bankAccountNumber'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'storeName': storeName,
      'logo': logo,
      'address': address,
      'city': city,
      'phone': phone,
      'email': email,
      'gstin': gstin,
      'upiId': upiId,
      'bankAccountNumber': bankAccountNumber,
    };
  }
}

class InvoicePaymentDetail {
  String? paymentMethod;
  double? amount;

  InvoicePaymentDetail({this.paymentMethod, this.amount});

  factory InvoicePaymentDetail.fromJson(Map<String, dynamic> json) {
    return InvoicePaymentDetail(
      paymentMethod: json['paymentMethod'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'paymentMethod': paymentMethod, 'amount': amount};
  }
}
