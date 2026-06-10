class GetAreaWiseSummaryReportModel {
  final String? fromDate;
  final String? toDate;
  final List<AreaWiseSummaryData>? areas;
  final double? grandTotalQty;

  GetAreaWiseSummaryReportModel({
    this.fromDate,
    this.toDate,
    this.areas,
    this.grandTotalQty,
  });

  factory GetAreaWiseSummaryReportModel.fromJson(Map<String, dynamic> json) {
    return GetAreaWiseSummaryReportModel(
      fromDate: json['fromDate'] as String?,
      toDate: json['toDate'] as String?,
      areas: json['areas'] != null
          ? (json['areas'] as List)
              .map((e) => AreaWiseSummaryData.fromJson(e))
              .toList()
          : null,
      grandTotalQty: (json['grandTotalQty'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'areas': areas?.map((e) => e.toJson()).toList(),
      'grandTotalQty': grandTotalQty,
    };
  }
}

class AreaWiseSummaryData {
  final String? areaName;
  final List<AreaWiseSummaryItem>? items;
  final double? totalQty;

  AreaWiseSummaryData({
    this.areaName,
    this.items,
    this.totalQty,
  });

  factory AreaWiseSummaryData.fromJson(Map<String, dynamic> json) {
    return AreaWiseSummaryData(
      areaName: json['areaName'] as String?,
      items: json['items'] != null
          ? (json['items'] as List)
              .map((e) => AreaWiseSummaryItem.fromJson(e))
              .toList()
          : null,
      totalQty: (json['totalQty'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'areaName': areaName,
      'customers': items?.map((e) => e.toJson()).toList(),
      'totalQty': totalQty,
    };
  }
}

class AreaWiseSummaryItem {
  final int? itemId;
  final String? itemName;
  final String? hsnCode;
  final int? variantId;
  final String? variantName;
  final double? qty;

  AreaWiseSummaryItem({
    this.itemId,
    this.itemName,
    this.hsnCode,
    this.variantId,
    this.variantName,
    this.qty,
  });

  factory AreaWiseSummaryItem.fromJson(Map<String, dynamic> json) {
    return AreaWiseSummaryItem(
      itemId: (json['itemId'] as num?)?.toInt(),
      itemName: json['itemName'] as String?,
      hsnCode: json['hsnCode'] as String?,
      variantId: (json['variantId'] as num?)?.toInt(),
      variantName: json['variantName'] as String?,
      qty: (json['qty'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'hsnCode': hsnCode,
      'variantId': variantId,
      'variantName': variantName,
      'qty': qty,
    };
  }
}
