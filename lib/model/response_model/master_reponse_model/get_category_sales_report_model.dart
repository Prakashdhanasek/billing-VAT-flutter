class GetCategorySalesReportModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final int? categoryId;
  final List<CategorySalesData>? categories;
  final CategorySalesTotal? total;

  GetCategorySalesReportModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.categoryId,
    this.categories,
    this.total,
  });

  factory GetCategorySalesReportModel.fromJson(Map<String, dynamic> json) {
    return GetCategorySalesReportModel(
      fromDate: json['fromDate'] as String?,
      toDate: json['toDate'] as String?,
      branchId: json['branchId'] as int?,
      categoryId: json['categoryId'] as int?,
      categories: json['categories'] != null
          ? (json['categories'] as List)
              .map((e) => CategorySalesData.fromJson(e))
              .toList()
          : null,
      total: json['total'] != null
          ? CategorySalesTotal.fromJson(json['total'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'branchId': branchId,
      'categoryId': categoryId,
      'categories': categories?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class CategorySalesData {
  final int? categoryId;
  final String? categoryCode;
  final String? subCategory;
  final int? quantity;
  final double? costValue;
  final double? saleValue;
  final double? profit;
  final double? profitMargin;

  CategorySalesData({
    this.categoryId,
    this.categoryCode,
    this.subCategory,
    this.quantity,
    this.costValue,
    this.saleValue,
    this.profit,
    this.profitMargin,
  });

  factory CategorySalesData.fromJson(Map<String, dynamic> json) {
    return CategorySalesData(
      categoryId: json['categoryId'] as int?,
      categoryCode: json['categoryCode'] as String?,
      subCategory: json['subCategory'] as String?,
      quantity: (json['quantity'] as num?)?.toInt(),
      costValue: (json['costValue'] as num?)?.toDouble(),
      saleValue: (json['saleValue'] as num?)?.toDouble(),
      profit: (json['profit'] as num?)?.toDouble(),
      profitMargin: (json['profitMargin'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categoryId': categoryId,
      'categoryCode': categoryCode,
      'subCategory': subCategory,
      'quantity': quantity,
      'costValue': costValue,
      'saleValue': saleValue,
      'profit': profit,
      'profitMargin': profitMargin,
    };
  }
}

class CategorySalesTotal {
  final int? totalQuantity;
  final double? totalCostValue;
  final double? totalSaleValue;
  final double? totalProfit;
  final double? totalProfitMargin;

  CategorySalesTotal({
    this.totalQuantity,
    this.totalCostValue,
    this.totalSaleValue,
    this.totalProfit,
    this.totalProfitMargin,
  });

  factory CategorySalesTotal.fromJson(Map<String, dynamic> json) {
    return CategorySalesTotal(
      totalQuantity: (json['totalQuantity'] as num?)?.toInt(),
      totalCostValue: (json['totalCostValue'] as num?)?.toDouble(),
      totalSaleValue: (json['totalSaleValue'] as num?)?.toDouble(),
      totalProfit: (json['totalProfit'] as num?)?.toDouble(),
      totalProfitMargin: (json['totalProfitMargin'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalQuantity': totalQuantity,
      'totalCostValue': totalCostValue,
      'totalSaleValue': totalSaleValue,
      'totalProfit': totalProfit,
      'totalProfitMargin': totalProfitMargin,
    };
  }
}
