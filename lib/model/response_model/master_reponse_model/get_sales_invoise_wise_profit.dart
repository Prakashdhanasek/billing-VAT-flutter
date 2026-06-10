class GetSalesInvoiceWiseProfitModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final int? customerId;
  final List<InvoiceWiseProfitData>? invoices;
  final InvoiceWiseProfitTotal? total;

  GetSalesInvoiceWiseProfitModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.customerId,
    this.invoices,
    this.total,
  });

  factory GetSalesInvoiceWiseProfitModel.fromJson(Map<String, dynamic> json) {
    return GetSalesInvoiceWiseProfitModel(
      fromDate: json['fromDate'] as String?,
      toDate: json['toDate'] as String?,
      branchId: json['branchId'] as int?,
      customerId: json['customerId'] as int?,
      invoices: json['invoices'] != null
          ? (json['invoices'] as List)
              .map((e) => InvoiceWiseProfitData.fromJson(e))
              .toList()
          : null,
      total: json['total'] != null
          ? InvoiceWiseProfitTotal.fromJson(json['total'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'branchId': branchId,
      'customerId': customerId,
      'invoices': invoices?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class InvoiceWiseProfitData {
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? customer;
  final double? grossAmount;
  final double? discount;
  final double? taxableAmount;
  final double? taxAmount;
  final double? roundOff;
  final double? cashDiscount;
  final double? billAmount;
  final double? costValue;
  final double? saleValue;
  final double? billProfit;

  InvoiceWiseProfitData({
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.customer,
    this.grossAmount,
    this.discount,
    this.taxableAmount,
    this.taxAmount,
    this.roundOff,
    this.cashDiscount,
    this.billAmount,
    this.costValue,
    this.saleValue,
    this.billProfit,
  });

  factory InvoiceWiseProfitData.fromJson(Map<String, dynamic> json) {
    return InvoiceWiseProfitData(
      invoiceDate: json['invoiceDate'] as String?,
      invoiceType: json['invoiceType'] as String?,
      invoiceNo: json['invoiceNo'] as String?,
      customer: json['customer'] as String?,
      grossAmount: (json['grossAmount'] as num?)?.toDouble(),
      discount: (json['discount'] as num?)?.toDouble(),
      taxableAmount: (json['taxableAmount'] as num?)?.toDouble(),
      taxAmount: (json['taxAmount'] as num?)?.toDouble(),
      roundOff: (json['roundOff'] as num?)?.toDouble(),
      cashDiscount: (json['cashDiscount'] as num?)?.toDouble(),
      billAmount: (json['billAmount'] as num?)?.toDouble(),
      costValue: (json['costValue'] as num?)?.toDouble(),
      saleValue: (json['saleValue'] as num?)?.toDouble(),
      billProfit: (json['billProfit'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceDate': invoiceDate,
      'invoiceType': invoiceType,
      'invoiceNo': invoiceNo,
      'customer': customer,
      'grossAmount': grossAmount,
      'discount': discount,
      'taxableAmount': taxableAmount,
      'taxAmount': taxAmount,
      'roundOff': roundOff,
      'cashDiscount': cashDiscount,
      'billAmount': billAmount,
      'costValue': costValue,
      'saleValue': saleValue,
      'billProfit': billProfit,
    };
  }
}

class InvoiceWiseProfitTotal {
  final double? totalGrossAmount;
  final double? totalDiscount;
  final double? totalTaxableAmount;
  final double? totalTaxAmount;
  final double? totalRoundOff;
  final double? totalCashDiscount;
  final double? totalBillAmount;
  final double? totalCostValue;
  final double? totalSaleValue;
  final double? totalBillProfit;

  InvoiceWiseProfitTotal({
    this.totalGrossAmount,
    this.totalDiscount,
    this.totalTaxableAmount,
    this.totalTaxAmount,
    this.totalRoundOff,
    this.totalCashDiscount,
    this.totalBillAmount,
    this.totalCostValue,
    this.totalSaleValue,
    this.totalBillProfit,
  });

  factory InvoiceWiseProfitTotal.fromJson(Map<String, dynamic> json) {
    return InvoiceWiseProfitTotal(
      totalGrossAmount: (json['totalGrossAmount'] as num?)?.toDouble(),
      totalDiscount: (json['totalDiscount'] as num?)?.toDouble(),
      totalTaxableAmount: (json['totalTaxableAmount'] as num?)?.toDouble(),
      totalTaxAmount: (json['totalTaxAmount'] as num?)?.toDouble(),
      totalRoundOff: (json['totalRoundOff'] as num?)?.toDouble(),
      totalCashDiscount: (json['totalCashDiscount'] as num?)?.toDouble(),
      totalBillAmount: (json['totalBillAmount'] as num?)?.toDouble(),
      totalCostValue: (json['totalCostValue'] as num?)?.toDouble(),
      totalSaleValue: (json['totalSaleValue'] as num?)?.toDouble(),
      totalBillProfit: (json['totalBillProfit'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalGrossAmount': totalGrossAmount,
      'totalDiscount': totalDiscount,
      'totalTaxableAmount': totalTaxableAmount,
      'totalTaxAmount': totalTaxAmount,
      'totalRoundOff': totalRoundOff,
      'totalCashDiscount': totalCashDiscount,
      'totalBillAmount': totalBillAmount,
      'totalCostValue': totalCostValue,
      'totalSaleValue': totalSaleValue,
      'totalBillProfit': totalBillProfit,
    };
  }
}
