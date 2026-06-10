class GetSalesByItemsResponseModel {
  String? fromDate;
  String? toDate;
  int? branchId;
  List<SalesByItemData>? items;
  SalesByItemsTotal? total;

  GetSalesByItemsResponseModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.items,
    this.total,
  });

  GetSalesByItemsResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["fromDate"] is String) {
      fromDate = json["fromDate"];
    }
    if (json["toDate"] is String) {
      toDate = json["toDate"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["items"] is List) {
      items = (json["items"] as List)
          .map((e) => SalesByItemData.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (json["total"] is Map) {
      total = SalesByItemsTotal.fromJson(
        Map<String, dynamic>.from(json["total"]),
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["fromDate"] = fromDate;
    data["toDate"] = toDate;
    data["branchId"] = branchId;
    if (items != null) {
      data["items"] = items!.map((e) => e.toJson()).toList();
    }
    if (total != null) {
      data["total"] = total!.toJson();
    }
    return data;
  }
}

class SalesByItemData {
  String? itemCode;
  String? itemName;
  int? variantId;
  String? variantName;
  num? quantity;
  num? costValue;
  num? saleValue;
  num? profit;
  num? profitMargin;

  SalesByItemData({
    this.itemCode,
    this.itemName,
    this.variantId,
    this.variantName,
    this.quantity,
    this.costValue,
    this.saleValue,
    this.profit,
    this.profitMargin,
  });

  SalesByItemData.fromJson(Map<String, dynamic> json) {
    if (json["itemCode"] is String) {
      itemCode = json["itemCode"];
    }
    if (json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if (json["variantId"] is num) {
      variantId = (json["variantId"] as num).toInt();
    }
    if (json["variantName"] is String) {
      variantName = json["variantName"];
    }
    if (json["quantity"] is num) {
      quantity = json["quantity"];
    }
    if (json["costValue"] is num) {
      costValue = json["costValue"];
    }
    if (json["saleValue"] is num) {
      saleValue = json["saleValue"];
    }
    if (json["profit"] is num) {
      profit = json["profit"];
    }
    if (json["profitMargin"] is num) {
      profitMargin = json["profitMargin"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["itemCode"] = itemCode;
    data["itemName"] = itemName;
    data["variantId"] = variantId;
    data["variantName"] = variantName;
    data["quantity"] = quantity;
    data["costValue"] = costValue;
    data["saleValue"] = saleValue;
    data["profit"] = profit;
    data["profitMargin"] = profitMargin;
    return data;
  }
}

class SalesByItemsTotal {
  num? totalQuantity;
  num? totalCostValue;
  num? totalSaleValue;
  num? totalProfit;
  num? totalProfitMargin;

  SalesByItemsTotal({
    this.totalQuantity,
    this.totalCostValue,
    this.totalSaleValue,
    this.totalProfit,
    this.totalProfitMargin,
  });

  SalesByItemsTotal.fromJson(Map<String, dynamic> json) {
    if (json["totalQuantity"] is num) {
      totalQuantity = json["totalQuantity"];
    }
    if (json["totalCostValue"] is num) {
      totalCostValue = json["totalCostValue"];
    }
    if (json["totalSaleValue"] is num) {
      totalSaleValue = json["totalSaleValue"];
    }
    if (json["totalProfit"] is num) {
      totalProfit = json["totalProfit"];
    }
    if (json["totalProfitMargin"] is num) {
      totalProfitMargin = json["totalProfitMargin"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["totalQuantity"] = totalQuantity;
    data["totalCostValue"] = totalCostValue;
    data["totalSaleValue"] = totalSaleValue;
    data["totalProfit"] = totalProfit;
    data["totalProfitMargin"] = totalProfitMargin;
    return data;
  }
}
