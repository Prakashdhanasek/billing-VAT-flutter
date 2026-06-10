class StockHistoryReportModel {
  final String? fromDate;
  final String? toDate;
  final int? productId;
  final String? productCode;
  final String? productName;
  final int? branchId;
  final List<StockHistoryDetail>? details;
  final StockHistoryTotal? total;

  StockHistoryReportModel({
    this.fromDate,
    this.toDate,
    this.productId,
    this.productCode,
    this.productName,
    this.branchId,
    this.details,
    this.total,
  });

  factory StockHistoryReportModel.fromJson(Map<String, dynamic> json) {
    return StockHistoryReportModel(
      fromDate: json['fromDate'],
      toDate: json['toDate'],
      productId: json['productId'],
      productCode: json['productCode'],
      productName: json['productName'],
      branchId: json['branchId'],
      details: json['details'] != null
          ? (json['details'] as List)
              .map((e) => StockHistoryDetail.fromJson(e))
              .toList()
          : null,
      total: json['total'] != null
          ? StockHistoryTotal.fromJson(json['total'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'productId': productId,
      'productCode': productCode,
      'productName': productName,
      'branchId': branchId,
      'details': details?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class StockHistoryDetail {
  final String? invoiceDate;
  final String? invoiceType;
  final String? invoiceNo;
  final String? party;
  final num? quantityIn;
  final num? quantityOut;

  StockHistoryDetail({
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.party,
    this.quantityIn,
    this.quantityOut,
  });

  factory StockHistoryDetail.fromJson(Map<String, dynamic> json) {
    return StockHistoryDetail(
      invoiceDate: json['invoiceDate'],
      invoiceType: json['invoiceType'],
      invoiceNo: json['invoiceNo'],
      party: json['party'],
      quantityIn: json['quantityIn'],
      quantityOut: json['quantityOut'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceDate': invoiceDate,
      'invoiceType': invoiceType,
      'invoiceNo': invoiceNo,
      'party': party,
      'quantityIn': quantityIn,
      'quantityOut': quantityOut,
    };
  }
}

class StockHistoryTotal {
  final num? totalQuantityIn;
  final num? totalQuantityOut;

  StockHistoryTotal({
    this.totalQuantityIn,
    this.totalQuantityOut,
  });

  factory StockHistoryTotal.fromJson(Map<String, dynamic> json) {
    return StockHistoryTotal(
      totalQuantityIn: json['totalQuantityIn'],
      totalQuantityOut: json['totalQuantityOut'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalQuantityIn': totalQuantityIn,
      'totalQuantityOut': totalQuantityOut,
    };
  }
}
