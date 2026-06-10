class GetDaybookResponseModel {
  String? fromDate;
  String? toDate;
  DaybookSummary? summary;
  List<DaybookTransaction>? transactions;

  GetDaybookResponseModel({
    this.fromDate,
    this.toDate,
    this.summary,
    this.transactions,
  });

  GetDaybookResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["fromDate"] is String) {
      fromDate = json["fromDate"];
    }
    if (json["toDate"] is String) {
      toDate = json["toDate"];
    }
    if (json["summary"] is Map) {
      summary = DaybookSummary.fromJson(json["summary"]);
    }
    if (json["transactions"] is List) {
      transactions = (json["transactions"] as List)
          .map((e) => DaybookTransaction.fromJson(e))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["fromDate"] = fromDate;
    _data["toDate"] = toDate;
    if (summary != null) {
      _data["summary"] = summary!.toJson();
    }
    if (transactions != null) {
      _data["transactions"] = transactions!.map((e) => e.toJson()).toList();
    }
    return _data;
  }
}

class DaybookSummary {
  num? totalGrossAmount;
  num? totalDiscount;
  num? totalTaxableAmount;
  num? totalExempted;
  num? totalTaxAmount;
  num? totalRoundOff;
  num? totalCashDiscount;
  num? totalCashAmount;
  num? totalCardAmount;
  num? totalUpiAmount;
  num? totalCreditAmount;
  num? totalBillAmount;
  int? totalSales;
  int? totalReturns;
  int? totalTransactions;

  DaybookSummary({
    this.totalGrossAmount,
    this.totalDiscount,
    this.totalTaxableAmount,
    this.totalExempted,
    this.totalTaxAmount,
    this.totalRoundOff,
    this.totalCashDiscount,
    this.totalCashAmount,
    this.totalCardAmount,
    this.totalUpiAmount,
    this.totalCreditAmount,
    this.totalBillAmount,
    this.totalSales,
    this.totalReturns,
    this.totalTransactions,
  });

  DaybookSummary.fromJson(Map<String, dynamic> json) {
    if (json["totalGrossAmount"] is num) {
      totalGrossAmount = json["totalGrossAmount"];
    }
    if (json["totalDiscount"] is num) {
      totalDiscount = json["totalDiscount"];
    }
    if (json["totalTaxableAmount"] is num) {
      totalTaxableAmount = json["totalTaxableAmount"];
    }
    if (json["totalExempted"] is num) {
      totalExempted = json["totalExempted"];
    }
    if (json["totalTaxAmount"] is num) {
      totalTaxAmount = json["totalTaxAmount"];
    }
    if (json["totalRoundOff"] is num) {
      totalRoundOff = json["totalRoundOff"];
    }
    if (json["totalCashDiscount"] is num) {
      totalCashDiscount = json["totalCashDiscount"];
    }
    if (json["totalCashAmount"] is num) {
      totalCashAmount = json["totalCashAmount"];
    }
    if (json["totalCardAmount"] is num) {
      totalCardAmount = json["totalCardAmount"];
    }
    if (json["totalUpiAmount"] is num) {
      totalUpiAmount = json["totalUpiAmount"];
    }
    if (json["totalCreditAmount"] is num) {
      totalCreditAmount = json["totalCreditAmount"];
    }
    if (json["totalBillAmount"] is num) {
      totalBillAmount = json["totalBillAmount"];
    }
    if (json["totalSales"] is int) {
      totalSales = json["totalSales"];
    }
    if (json["totalReturns"] is int) {
      totalReturns = json["totalReturns"];
    }
    if (json["totalTransactions"] is int) {
      totalTransactions = json["totalTransactions"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["totalGrossAmount"] = totalGrossAmount;
    _data["totalDiscount"] = totalDiscount;
    _data["totalTaxableAmount"] = totalTaxableAmount;
    _data["totalExempted"] = totalExempted;
    _data["totalTaxAmount"] = totalTaxAmount;
    _data["totalRoundOff"] = totalRoundOff;
    _data["totalCashDiscount"] = totalCashDiscount;
    _data["totalCashAmount"] = totalCashAmount;
    _data["totalCardAmount"] = totalCardAmount;
    _data["totalUpiAmount"] = totalUpiAmount;
    _data["totalCreditAmount"] = totalCreditAmount;
    _data["totalBillAmount"] = totalBillAmount;
    _data["totalSales"] = totalSales;
    _data["totalReturns"] = totalReturns;
    _data["totalTransactions"] = totalTransactions;
    return _data;
  }
}

class DaybookTransaction {
  int? no;
  String? invoiceDate;
  String? invoiceType;
  String? invoiceNo;
  String? mop;
  String? party;
  String? gstin;
  String? taxType;
  String? contactNo;
  num? grossAmount;
  num? discount;
  num? taxableAmount;
  num? exempted;
  num? taxAmount;
  num? roundOff;
  num? cashDiscount;
  num? cashAmount;
  num? cardAmount;
  num? upiAmount;
  num? creditAmount;
  num? billAmount;

  DaybookTransaction({
    this.no,
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.mop,
    this.party,
    this.gstin,
    this.taxType,
    this.contactNo,
    this.grossAmount,
    this.discount,
    this.taxableAmount,
    this.exempted,
    this.taxAmount,
    this.roundOff,
    this.cashDiscount,
    this.cashAmount,
    this.cardAmount,
    this.upiAmount,
    this.creditAmount,
    this.billAmount,
  });

  DaybookTransaction.fromJson(Map<String, dynamic> json) {
    if (json["no"] is int) {
      no = json["no"];
    }
    if (json["invoiceDate"] is String) {
      invoiceDate = json["invoiceDate"];
    }
    if (json["invoiceType"] is String) {
      invoiceType = json["invoiceType"];
    }
    if (json["invoiceNo"] is String) {
      invoiceNo = json["invoiceNo"];
    }
    if (json["mop"] is String) {
      mop = json["mop"];
    }
    if (json["party"] is String) {
      party = json["party"];
    }
    if (json["gstin"] is String) {
      gstin = json["gstin"];
    }
    if (json["taxType"] is String) {
      taxType = json["taxType"];
    }
    if (json["contactNo"] is String) {
      contactNo = json["contactNo"];
    }
    if (json["grossAmount"] is num) {
      grossAmount = json["grossAmount"];
    }
    if (json["discount"] is num) {
      discount = json["discount"];
    }
    if (json["taxableAmount"] is num) {
      taxableAmount = json["taxableAmount"];
    }
    if (json["exempted"] is num) {
      exempted = json["exempted"];
    }
    if (json["taxAmount"] is num) {
      taxAmount = json["taxAmount"];
    }
    if (json["roundOff"] is num) {
      roundOff = json["roundOff"];
    }
    if (json["cashDiscount"] is num) {
      cashDiscount = json["cashDiscount"];
    }
    if (json["cashAmount"] is num) {
      cashAmount = json["cashAmount"];
    }
    if (json["cardAmount"] is num) {
      cardAmount = json["cardAmount"];
    }
    if (json["upiAmount"] is num) {
      upiAmount = json["upiAmount"];
    }
    if (json["creditAmount"] is num) {
      creditAmount = json["creditAmount"];
    }
    if (json["billAmount"] is num) {
      billAmount = json["billAmount"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["no"] = no;
    _data["invoiceDate"] = invoiceDate;
    _data["invoiceType"] = invoiceType;
    _data["invoiceNo"] = invoiceNo;
    _data["mop"] = mop;
    _data["party"] = party;
    _data["gstin"] = gstin;
    _data["taxType"] = taxType;
    _data["contactNo"] = contactNo;
    _data["grossAmount"] = grossAmount;
    _data["discount"] = discount;
    _data["taxableAmount"] = taxableAmount;
    _data["exempted"] = exempted;
    _data["taxAmount"] = taxAmount;
    _data["roundOff"] = roundOff;
    _data["cashDiscount"] = cashDiscount;
    _data["cashAmount"] = cashAmount;
    _data["cardAmount"] = cardAmount;
    _data["upiAmount"] = upiAmount;
    _data["creditAmount"] = creditAmount;
    _data["billAmount"] = billAmount;
    return _data;
  }
}
