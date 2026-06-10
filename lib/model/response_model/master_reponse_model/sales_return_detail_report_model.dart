class SalesReturnDetailRow {
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? mop;
  final String? customer;
  final String? taxType;
  final String? contactNo;
  final String? address;
  final num? grossAmount;
  final num? discount;
  final num? taxableAmount;
  final num? cgstAmount;
  final num? sgstAmount;
  final num? roundOff;
  final num? billAmount;
  final String? productCode;
  final String? productName;
  final String? variantName;
  final String? barcode;
  final num? quantity;
  final String? unit;
  final num? price;
  final num? cost;
  final num? gstPercent;
  final num? amount;
  final num? itemDiscount;
  final num? taxable;
  final num? tax;
  final num? netAmount;

  SalesReturnDetailRow({
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.mop,
    this.customer,
    this.taxType,
    this.contactNo,
    this.address,
    this.grossAmount,
    this.discount,
    this.taxableAmount,
    this.cgstAmount,
    this.sgstAmount,
    this.roundOff,
    this.billAmount,
    this.productCode,
    this.productName,
    this.variantName,
    this.barcode,
    this.quantity,
    this.unit,
    this.price,
    this.cost,
    this.gstPercent,
    this.amount,
    this.itemDiscount,
    this.taxable,
    this.tax,
    this.netAmount,
  });

  factory SalesReturnDetailRow.fromJson(Map<String, dynamic> json) {
    return SalesReturnDetailRow(
      invoiceDate: json['invoiceDate']?.toString(),
      invoiceType: json['invoiceType']?.toString(),
      invoiceNo: json['invoiceNo']?.toString(),
      mop: json['mop']?.toString(),
      customer: json['customer']?.toString(),
      taxType: json['taxType']?.toString(),
      contactNo: json['contactNo']?.toString(),
      address: json['address']?.toString(),
      grossAmount: json['grossAmount'] as num?,
      discount: json['discount'] as num?,
      taxableAmount: json['taxableAmount'] as num?,
      cgstAmount: json['cgstAmount'] as num?,
      sgstAmount: json['sgstAmount'] as num?,
      roundOff: json['roundOff'] as num?,
      billAmount: json['billAmount'] as num?,
      productCode: json['productCode']?.toString(),
      productName: json['productName']?.toString(),
      variantName: json['variantName']?.toString(),
      barcode: json['barcode']?.toString(),
      quantity: json['quantity'] as num?,
      unit: json['unit']?.toString(),
      price: json['price'] as num?,
      cost: json['cost'] as num?,
      gstPercent: json['gstPercent'] as num?,
      amount: json['amount'] as num?,
      itemDiscount: json['itemDiscount'] as num?,
      taxable: json['taxable'] as num?,
      tax: json['tax'] as num?,
      netAmount: json['netAmount'] as num?,
    );
  }
}

class SalesReturnDetailTotal {
  final num grossAmount;
  final num discount;
  final num taxableAmount;
  final num cgstAmount;
  final num sgstAmount;
  final num roundOff;
  final num billAmount;
  final num totalQuantity;
  final num totalAmount;
  final num totalTaxable;
  final num totalTax;

  SalesReturnDetailTotal({
    required this.grossAmount,
    required this.discount,
    required this.taxableAmount,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.roundOff,
    required this.billAmount,
    required this.totalQuantity,
    required this.totalAmount,
    required this.totalTaxable,
    required this.totalTax,
  });

  factory SalesReturnDetailTotal.fromJson(Map<String, dynamic> json) {
    return SalesReturnDetailTotal(
      grossAmount: json['grossAmount'] as num? ?? 0,
      discount: json['discount'] as num? ?? 0,
      taxableAmount: json['taxableAmount'] as num? ?? 0,
      cgstAmount: json['cgstAmount'] as num? ?? 0,
      sgstAmount: json['sgstAmount'] as num? ?? 0,
      roundOff: json['roundOff'] as num? ?? 0,
      billAmount: json['billAmount'] as num? ?? 0,
      totalQuantity: json['totalQuantity'] as num? ?? 0,
      totalAmount: json['totalAmount'] as num? ?? 0,
      totalTaxable: json['totalTaxable'] as num? ?? 0,
      totalTax: json['totalTax'] as num? ?? 0,
    );
  }
}

class SalesReturnDetailResponse {
  final List<SalesReturnDetailRow> rows;
  final SalesReturnDetailTotal total;

  SalesReturnDetailResponse({
    required this.rows,
    required this.total,
  });

  factory SalesReturnDetailResponse.fromJson(Map<String, dynamic> json) {
    final rowsList = (json['rows'] as List<dynamic>? ?? [])
        .map((e) => SalesReturnDetailRow.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalObj = json['total'] != null
        ? SalesReturnDetailTotal.fromJson(json['total'] as Map<String, dynamic>)
        : SalesReturnDetailTotal(
            grossAmount: 0,
            discount: 0,
            taxableAmount: 0,
            cgstAmount: 0,
            sgstAmount: 0,
            roundOff: 0,
            billAmount: 0,
            totalQuantity: 0,
            totalAmount: 0,
            totalTaxable: 0,
            totalTax: 0,
          );
    return SalesReturnDetailResponse(rows: rowsList, total: totalObj);
  }
}
