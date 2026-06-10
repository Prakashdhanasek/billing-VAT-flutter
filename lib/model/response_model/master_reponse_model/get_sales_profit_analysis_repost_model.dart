class GetSalesProfitAnalysisReportModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final int? categoryId;
  final int? itemId;
  final List<SalesProfitAnalysisData>? details;
  final SalesProfitAnalysisTotal? total;

  GetSalesProfitAnalysisReportModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.categoryId,
    this.itemId,
    this.details,
    this.total,
  });

  factory GetSalesProfitAnalysisReportModel.fromJson(Map<String, dynamic> json) {
    return GetSalesProfitAnalysisReportModel(
      fromDate: json['fromDate'] as String?,
      toDate: json['toDate'] as String?,
      branchId: json['branchId'] as int?,
      categoryId: json['categoryId'] as int?,
      itemId: json['itemId'] as int?,
      details: json['details'] != null
          ? (json['details'] as List<dynamic>)
              .map((e) => SalesProfitAnalysisData.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      total: json['total'] != null
          ? SalesProfitAnalysisTotal.fromJson(json['total'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'branchId': branchId,
      'categoryId': categoryId,
      'itemId': itemId,
      'details': details?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class SalesProfitAnalysisData {
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? itemCode;
  final String? itemName;
  final int? variantId;
  final String? variantName;
  final int? quantity;
  final num? price;
  final num? taxable;
  final num? taxAmount;
  final num? netAmount;
  final num? costValue;
  final num? saleValue;
  final num? profit;

  SalesProfitAnalysisData({
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.itemCode,
    this.itemName,
    this.variantId,
    this.variantName,
    this.quantity,
    this.price,
    this.taxable,
    this.taxAmount,
    this.netAmount,
    this.costValue,
    this.saleValue,
    this.profit,
  });

  factory SalesProfitAnalysisData.fromJson(Map<String, dynamic> json) {
    return SalesProfitAnalysisData(
      invoiceDate: json['invoiceDate'] as String?,
      invoiceType: json['invoiceType'] as String?,
      invoiceNo: json['invoiceNo'] as String?,
      itemCode: json['itemCode'] as String?,
      itemName: json['itemName'] as String?,
      variantId: json['variantId'] as int?,
      variantName: json['variantName'] as String?,
      quantity: (json['quantity'] as num?)?.toInt(),
      price: json['price'] as num?,
      taxable: json['taxable'] as num?,
      taxAmount: json['taxAmount'] as num?,
      netAmount: json['netAmount'] as num?,
      costValue: json['costValue'] as num?,
      saleValue: json['saleValue'] as num?,
      profit: json['profit'] as num?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceDate': invoiceDate,
      'invoiceType': invoiceType,
      'invoiceNo': invoiceNo,
      'itemCode': itemCode,
      'itemName': itemName,
      'variantId': variantId,
      'variantName': variantName,
      'quantity': quantity,
      'price': price,
      'taxable': taxable,
      'taxAmount': taxAmount,
      'netAmount': netAmount,
      'costValue': costValue,
      'saleValue': saleValue,
      'profit': profit,
    };
  }
}

class SalesProfitAnalysisTotal {
  final int? totalQuantity;
  final num? totalTaxable;
  final num? totalTaxAmount;
  final num? totalNetAmount;
  final num? totalCostValue;
  final num? totalSaleValue;
  final num? totalProfit;

  SalesProfitAnalysisTotal({
    this.totalQuantity,
    this.totalTaxable,
    this.totalTaxAmount,
    this.totalNetAmount,
    this.totalCostValue,
    this.totalSaleValue,
    this.totalProfit,
  });

  factory SalesProfitAnalysisTotal.fromJson(Map<String, dynamic> json) {
    return SalesProfitAnalysisTotal(
      totalQuantity: (json['totalQuantity'] as num?)?.toInt(),
      totalTaxable: json['totalTaxable'] as num?,
      totalTaxAmount: json['totalTaxAmount'] as num?,
      totalNetAmount: json['totalNetAmount'] as num?,
      totalCostValue: json['totalCostValue'] as num?,
      totalSaleValue: json['totalSaleValue'] as num?,
      totalProfit: json['totalProfit'] as num?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalQuantity': totalQuantity,
      'totalTaxable': totalTaxable,
      'totalTaxAmount': totalTaxAmount,
      'totalNetAmount': totalNetAmount,
      'totalCostValue': totalCostValue,
      'totalSaleValue': totalSaleValue,
      'totalProfit': totalProfit,
    };
  }
}
