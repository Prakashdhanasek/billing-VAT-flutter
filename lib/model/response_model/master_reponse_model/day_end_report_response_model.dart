class DayEndReportResponseModel {
  String? reportDate;
  bool? isClosed;
  String? closingId;
  String? shopOpeningTime;
  bool? canCloseDayEnd;
  SalesSummary? salesSummary;
  CashFlowSummary? cashFlowSummary;

  DayEndReportResponseModel({
    this.reportDate,
    this.isClosed,
    this.closingId,
    this.shopOpeningTime,
    this.canCloseDayEnd,
    this.salesSummary,
    this.cashFlowSummary,
  });

  DayEndReportResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["reportDate"] is String) {
      reportDate = json["reportDate"];
    }
    if (json["isClosed"] is bool) {
      isClosed = json["isClosed"];
    }
    if (json["closingId"] is String) {
      closingId = json["closingId"];
    }
    if (json["shopOpeningTime"] is String) {
      shopOpeningTime = json["shopOpeningTime"];
    }
    if (json["canCloseDayEnd"] is bool) {
      canCloseDayEnd = json["canCloseDayEnd"];
    }
    if (json["salesSummary"] is Map) {
      salesSummary = SalesSummary.fromJson(json["salesSummary"]);
    }
    if (json["cashFlowSummary"] is Map) {
      cashFlowSummary = CashFlowSummary.fromJson(json["cashFlowSummary"]);
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["reportDate"] = reportDate;
    _data["isClosed"] = isClosed;
    _data["closingId"] = closingId;
    _data["shopOpeningTime"] = shopOpeningTime;
    _data["canCloseDayEnd"] = canCloseDayEnd;
    if (salesSummary != null) {
      _data["salesSummary"] = salesSummary!.toJson();
    }
    if (cashFlowSummary != null) {
      _data["cashFlowSummary"] = cashFlowSummary!.toJson();
    }
    return _data;
  }
}

class SalesSummary {
  num? totalSales;
  num? totalReturn;
  num? totalCharges;
  num? totalDiscount;
  num? totalTaxAmount;
  num? totalRoundOff;
  num? netSales;

  SalesSummary({
    this.totalSales,
    this.totalReturn,
    this.totalCharges,
    this.totalDiscount,
    this.totalTaxAmount,
    this.totalRoundOff,
    this.netSales,
  });

  SalesSummary.fromJson(Map<String, dynamic> json) {
    if (json["totalSales"] is num) {
      totalSales = json["totalSales"];
    }
    if (json["totalReturn"] is num) {
      totalReturn = json["totalReturn"];
    }
    if (json["totalCharges"] is num) {
      totalCharges = json["totalCharges"];
    }
    if (json["totalDiscount"] is num) {
      totalDiscount = json["totalDiscount"];
    }
    if (json["totalTaxAmount"] is num) {
      totalTaxAmount = json["totalTaxAmount"];
    }
    if (json["totalRoundOff"] is num) {
      totalRoundOff = json["totalRoundOff"];
    }
    if (json["netSales"] is num) {
      netSales = json["netSales"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["totalSales"] = totalSales;
    _data["totalReturn"] = totalReturn;
    _data["totalCharges"] = totalCharges;
    _data["totalDiscount"] = totalDiscount;
    _data["totalTaxAmount"] = totalTaxAmount;
    _data["totalRoundOff"] = totalRoundOff;
    _data["netSales"] = netSales;
    return _data;
  }
}

class CashFlowSummary {
  num? openingCash;
  num? salesInCash;
  num? salesInCredit;
  num? salesInCard;
  num? salesInUpi;
  num? salesReturnCash;
  num? salesReturnCard;
  num? salesReturnCreditNote;
  num? salesOrderAdvanceCash;
  num? salesOrderAdvanceCard;
  num? purchaseCash;
  num? purchaseCredit;
  num? purchaseReturnCash;
  num? purchaseReturnCredit;
  num? receiptInCash;
  num? paymentInCash;
  num? netCashOnHand;

  CashFlowSummary({
    this.openingCash,
    this.salesInCash,
    this.salesInCredit,
    this.salesInCard,
    this.salesInUpi,
    this.salesReturnCash,
    this.salesReturnCard,
    this.salesReturnCreditNote,
    this.salesOrderAdvanceCash,
    this.salesOrderAdvanceCard,
    this.purchaseCash,
    this.purchaseCredit,
    this.purchaseReturnCash,
    this.purchaseReturnCredit,
    this.receiptInCash,
    this.paymentInCash,
    this.netCashOnHand,
  });

  CashFlowSummary.fromJson(Map<String, dynamic> json) {
    if (json["openingCash"] is num) {
      openingCash = json["openingCash"];
    }
    if (json["salesInCash"] is num) {
      salesInCash = json["salesInCash"];
    }
    if (json["salesInCredit"] is num) {
      salesInCredit = json["salesInCredit"];
    }
    if (json["salesInCard"] is num) {
      salesInCard = json["salesInCard"];
    }
    if (json["salesInUpi"] is num) {
      salesInUpi = json["salesInUpi"];
    }
    if (json["salesReturnCash"] is num) {
      salesReturnCash = json["salesReturnCash"];
    }
    if (json["salesReturnCard"] is num) {
      salesReturnCard = json["salesReturnCard"];
    }
    if (json["salesReturnCreditNote"] is num) {
      salesReturnCreditNote = json["salesReturnCreditNote"];
    }
    if (json["salesOrderAdvanceCash"] is num) {
      salesOrderAdvanceCash = json["salesOrderAdvanceCash"];
    }
    if (json["salesOrderAdvanceCard"] is num) {
      salesOrderAdvanceCard = json["salesOrderAdvanceCard"];
    }
    if (json["purchaseCash"] is num) {
      purchaseCash = json["purchaseCash"];
    }
    if (json["purchaseCredit"] is num) {
      purchaseCredit = json["purchaseCredit"];
    }
    if (json["purchaseReturnCash"] is num) {
      purchaseReturnCash = json["purchaseReturnCash"];
    }
    if (json["purchaseReturnCredit"] is num) {
      purchaseReturnCredit = json["purchaseReturnCredit"];
    }
    if (json["receiptInCash"] is num) {
      receiptInCash = json["receiptInCash"];
    }
    if (json["paymentInCash"] is num) {
      paymentInCash = json["paymentInCash"];
    }
    if (json["netCashOnHand"] is num) {
      netCashOnHand = json["netCashOnHand"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["openingCash"] = openingCash;
    _data["salesInCash"] = salesInCash;
    _data["salesInCredit"] = salesInCredit;
    _data["salesInCard"] = salesInCard;
    _data["salesInUpi"] = salesInUpi;
    _data["salesReturnCash"] = salesReturnCash;
    _data["salesReturnCard"] = salesReturnCard;
    _data["salesReturnCreditNote"] = salesReturnCreditNote;
    _data["salesOrderAdvanceCash"] = salesOrderAdvanceCash;
    _data["salesOrderAdvanceCard"] = salesOrderAdvanceCard;
    _data["purchaseCash"] = purchaseCash;
    _data["purchaseCredit"] = purchaseCredit;
    _data["purchaseReturnCash"] = purchaseReturnCash;
    _data["purchaseReturnCredit"] = purchaseReturnCredit;
    _data["receiptInCash"] = receiptInCash;
    _data["paymentInCash"] = paymentInCash;
    _data["netCashOnHand"] = netCashOnHand;
    return _data;
  }
}
