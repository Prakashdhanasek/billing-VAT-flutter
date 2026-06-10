class StockCategoryReportModel {
  final String? toDate;
  final int? categoryId;
  final String? categoryName;
  final int? branchId;
  final List<StockCategoryDetail>? details;
  final StockCategoryTotal? total;

  StockCategoryReportModel({
    this.toDate,
    this.categoryId,
    this.categoryName,
    this.branchId,
    this.details,
    this.total,
  });

  factory StockCategoryReportModel.fromJson(Map<String, dynamic> json) {
    return StockCategoryReportModel(
      toDate: json['toDate'] as String?,
      categoryId: json['categoryId'] as int?,
      categoryName: json['categoryName'] as String?,
      branchId: json['branchId'] as int?,
      details: json['details'] != null
          ? (json['details'] as List)
              .map((e) => StockCategoryDetail.fromJson(e))
              .toList()
          : null,
      total: json['total'] != null
          ? StockCategoryTotal.fromJson(json['total'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'toDate': toDate,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'branchId': branchId,
      'details': details?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class StockCategoryDetail {
  final int? slNo;
  final String? itemCode;
  final String? itemName;
  final String? variantName;
  final num? quantity;
  final String? unit;
  final num? pRate;
  final num? stockValue;

  StockCategoryDetail({
    this.slNo,
    this.itemCode,
    this.itemName,
    this.variantName,
    this.quantity,
    this.unit,
    this.pRate,
    this.stockValue,
  });

  factory StockCategoryDetail.fromJson(Map<String, dynamic> json) {
    return StockCategoryDetail(
      slNo: json['slNo'] as int?,
      itemCode: json['itemCode'] as String?,
      itemName: json['itemName'] as String?,
      variantName: json['variantName'] as String?,
      quantity: json['quantity'] as num?,
      unit: json['unit'] as String?,
      pRate: json['pRate'] as num?,
      stockValue: json['stockValue'] as num?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'slNo': slNo,
      'itemCode': itemCode,
      'itemName': itemName,
      'variantName': variantName,
      'quantity': quantity,
      'unit': unit,
      'pRate': pRate,
      'stockValue': stockValue,
    };
  }
}

class StockCategoryTotal {
  final num? totalQuantity;
  final num? totalPRate;
  final num? totalStockValue;

  StockCategoryTotal({
    this.totalQuantity,
    this.totalPRate,
    this.totalStockValue,
  });

  factory StockCategoryTotal.fromJson(Map<String, dynamic> json) {
    return StockCategoryTotal(
      totalQuantity: json['totalQuantity'] as num?,
      totalPRate: json['totalPRate'] as num?,
      totalStockValue: json['totalStockValue'] as num?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalQuantity': totalQuantity,
      'totalPRate': totalPRate,
      'totalStockValue': totalStockValue,
    };
  }
}
