class StockManufacturerReportModel {
  String? toDate;
  int? manufacturerId;
  String? manufacturerName;
  int? branchId;
  List<StockManufacturerDetail>? details;
  StockManufacturerTotal? total;

  StockManufacturerReportModel({
    this.toDate,
    this.manufacturerId,
    this.manufacturerName,
    this.branchId,
    this.details,
    this.total,
  });

  StockManufacturerReportModel.fromJson(Map<String, dynamic> json) {
    toDate = json['toDate'];
    manufacturerId = json['manufacturerId'];
    manufacturerName = json['manufacturerName'];
    branchId = json['branchId'];
    if (json['details'] != null) {
      details = <StockManufacturerDetail>[];
      json['details'].forEach((v) {
        details!.add(StockManufacturerDetail.fromJson(v));
      });
    }
    total = json['total'] != null
        ? StockManufacturerTotal.fromJson(json['total'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['toDate'] = toDate;
    data['manufacturerId'] = manufacturerId;
    data['manufacturerName'] = manufacturerName;
    data['branchId'] = branchId;
    if (details != null) {
      data['details'] = details!.map((v) => v.toJson()).toList();
    }
    if (total != null) {
      data['total'] = total!.toJson();
    }
    return data;
  }
}

class StockManufacturerDetail {
  int? slNo;
  String? itemCode;
  String? itemName;
  String? variantName;
  num? quantity;
  String? unit;
  num? pRate;
  num? stockValue;

  StockManufacturerDetail({
    this.slNo,
    this.itemCode,
    this.itemName,
    this.variantName,
    this.quantity,
    this.unit,
    this.pRate,
    this.stockValue,
  });

  StockManufacturerDetail.fromJson(Map<String, dynamic> json) {
    slNo = json['slNo'];
    itemCode = json['itemCode'];
    itemName = json['itemName'];
    variantName = json['variantName'];
    quantity = json['quantity'];
    unit = json['unit'];
    pRate = json['pRate'];
    stockValue = json['stockValue'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['slNo'] = slNo;
    data['itemCode'] = itemCode;
    data['itemName'] = itemName;
    data['variantName'] = variantName;
    data['quantity'] = quantity;
    data['unit'] = unit;
    data['pRate'] = pRate;
    data['stockValue'] = stockValue;
    return data;
  }
}

class StockManufacturerTotal {
  num? totalQuantity;
  num? totalPRate;
  num? totalStockValue;

  StockManufacturerTotal({
    this.totalQuantity,
    this.totalPRate,
    this.totalStockValue,
  });

  StockManufacturerTotal.fromJson(Map<String, dynamic> json) {
    totalQuantity = json['totalQuantity'];
    totalPRate = json['totalPRate'];
    totalStockValue = json['totalStockValue'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalQuantity'] = totalQuantity;
    data['totalPRate'] = totalPRate;
    data['totalStockValue'] = totalStockValue;
    return data;
  }
}
