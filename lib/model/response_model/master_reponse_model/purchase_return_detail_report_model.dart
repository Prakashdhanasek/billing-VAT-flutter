class PurchaseReturnDetailRow {
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? purchaseInvoiceNo;
  final String? mop;
  final String? vendor;
  final String? taxType;
  final String? contactNo;
  final String? address;
  final num? grossAmount;
  final num? discount;
  final num? taxableAmount;
  final num? cgstAmount;
  final num? sgstAmount;
  final num? igstAmount;
  final num? roundOff;
  final num? billAmount;
  final String? productCode;
  final String? productName;
  final String? variantName;
  final String? barcode;
  final num? quantity;
  final String? unit;
  final num? price;
  final num? gstPercent;
  final num? amount;
  final num? itemDiscount;
  final num? taxable;
  final num? tax;
  final num? netAmount;

  PurchaseReturnDetailRow({
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.purchaseInvoiceNo,
    this.mop,
    this.vendor,
    this.taxType,
    this.contactNo,
    this.address,
    this.grossAmount,
    this.discount,
    this.taxableAmount,
    this.cgstAmount,
    this.sgstAmount,
    this.igstAmount,
    this.roundOff,
    this.billAmount,
    this.productCode,
    this.productName,
    this.variantName,
    this.barcode,
    this.quantity,
    this.unit,
    this.price,
    this.gstPercent,
    this.amount,
    this.itemDiscount,
    this.taxable,
    this.tax,
    this.netAmount,
  });

  factory PurchaseReturnDetailRow.fromJson(Map<String, dynamic> json) {
    return PurchaseReturnDetailRow(
      invoiceDate: json['invoiceDate']?.toString(),
      invoiceType: json['invoiceType']?.toString(),
      invoiceNo: json['invoiceNo']?.toString(),
      purchaseInvoiceNo: json['purchaseInvoiceNo']?.toString(),
      mop: json['mop']?.toString(),
      vendor: json['vendor']?.toString(),
      taxType: json['taxType']?.toString(),
      contactNo: json['contactNo']?.toString(),
      address: json['address']?.toString(),
      grossAmount: json['grossAmount'] as num?,
      discount: json['discount'] as num?,
      taxableAmount: json['taxableAmount'] as num?,
      cgstAmount: json['cgstAmount'] as num?,
      sgstAmount: json['sgstAmount'] as num?,
      igstAmount: json['igstAmount'] as num?,
      roundOff: json['roundOff'] as num?,
      billAmount: json['billAmount'] as num?,
      productCode: json['productCode']?.toString(),
      productName: json['productName']?.toString(),
      variantName: json['variantName']?.toString(),
      barcode: json['barcode']?.toString(),
      quantity: json['quantity'] as num?,
      unit: json['unit']?.toString(),
      price: json['price'] as num?,
      gstPercent: json['gstPercent'] as num?,
      amount: json['amount'] as num?,
      itemDiscount: json['itemDiscount'] as num?,
      taxable: json['taxable'] as num?,
      tax: json['tax'] as num?,
      netAmount: json['netAmount'] as num?,
    );
  }
}

class PurchaseReturnDetailTotal {
  final num? grossAmount;
  final num? discount;
  final num? taxableAmount;
  final num? cgstAmount;
  final num? sgstAmount;
  final num? igstAmount;
  final num? roundOff;
  final num? billAmount;
  final num? totalQuantity;
  final num? totalAmount;
  final num? totalTaxable;
  final num? totalTax;

  PurchaseReturnDetailTotal({
    this.grossAmount,
    this.discount,
    this.taxableAmount,
    this.cgstAmount,
    this.sgstAmount,
    this.igstAmount,
    this.roundOff,
    this.billAmount,
    this.totalQuantity,
    this.totalAmount,
    this.totalTaxable,
    this.totalTax,
  });

  factory PurchaseReturnDetailTotal.fromJson(Map<String, dynamic> json) {
    return PurchaseReturnDetailTotal(
      grossAmount: json['grossAmount'] as num?,
      discount: json['discount'] as num?,
      taxableAmount: json['taxableAmount'] as num?,
      cgstAmount: json['cgstAmount'] as num?,
      sgstAmount: json['sgstAmount'] as num?,
      igstAmount: json['igstAmount'] as num?,
      roundOff: json['roundOff'] as num?,
      billAmount: json['billAmount'] as num?,
      totalQuantity: json['totalQuantity'] as num?,
      totalAmount: json['totalAmount'] as num?,
      totalTaxable: json['totalTaxable'] as num?,
      totalTax: json['totalTax'] as num?,
    );
  }
}

class PurchaseReturnDetailResponse {
  final List<PurchaseReturnDetailRow> rows;
  final PurchaseReturnDetailTotal? total;

  PurchaseReturnDetailResponse({required this.rows, this.total});

  factory PurchaseReturnDetailResponse.fromJson(Map<String, dynamic> json) {
    return PurchaseReturnDetailResponse(
      rows: (json['rows'] as List?)
              ?.map((e) =>
                  PurchaseReturnDetailRow.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      total: json['total'] != null
          ? PurchaseReturnDetailTotal.fromJson(
              json['total'] as Map<String, dynamic>)
          : null,
    );
  }
}
