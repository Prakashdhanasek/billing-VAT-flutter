class PurchaseTaxSplitResponseModel {
  String? fromDate;
  String? toDate;
  int? branchId;
  List<PurchaseTaxSplitDetail>? details;
  PurchaseTaxSplitTotal? total;

  PurchaseTaxSplitResponseModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.details,
    this.total,
  });

  PurchaseTaxSplitResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["fromDate"] is String) {
      fromDate = json["fromDate"];
    }
    if (json["toDate"] is String) {
      toDate = json["toDate"];
    }
    if (json["branchId"] is int) {
      branchId = json["branchId"];
    }
    if (json["details"] is List) {
      details = (json["details"] as List)
          .map((e) => PurchaseTaxSplitDetail.fromJson(e))
          .toList();
    }
    if (json["total"] is Map) {
      total = PurchaseTaxSplitTotal.fromJson(json["total"]);
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["fromDate"] = fromDate;
    data["toDate"] = toDate;
    data["branchId"] = branchId;
    if (details != null) {
      data["details"] = details!.map((e) => e.toJson()).toList();
    }
    if (total != null) {
      data["total"] = total!.toJson();
    }
    return data;
  }
}

class PurchaseTaxSplitDetail {
  int? no;
  String? invoiceDate;
  String? invoiceType;
  String? invoiceNo;
  String? party;
  String? mop;
  String? gstin;
  num? amount0;
  num? sgst0;
  num? cgst0;
  num? amount1;
  num? sgst1;
  num? cgst1;
  num? amount3;
  num? sgst3;
  num? cgst3;
  num? amount5;
  num? sgst5;
  num? cgst5;
  num? amount12;
  num? sgst12;
  num? cgst12;
  num? amount18;
  num? sgst18;
  num? cgst18;
  num? amount40;
  num? sgst40;
  num? cgst40;
  num? cashDiscount;
  num? roundOff;
  num? total;

  PurchaseTaxSplitDetail({
    this.no,
    this.invoiceDate,
    this.invoiceType,
    this.invoiceNo,
    this.party,
    this.mop,
    this.gstin,
    this.amount0,
    this.sgst0,
    this.cgst0,
    this.amount1,
    this.sgst1,
    this.cgst1,
    this.amount3,
    this.sgst3,
    this.cgst3,
    this.amount5,
    this.sgst5,
    this.cgst5,
    this.amount12,
    this.sgst12,
    this.cgst12,
    this.amount18,
    this.sgst18,
    this.cgst18,
    this.amount40,
    this.sgst40,
    this.cgst40,
    this.cashDiscount,
    this.roundOff,
    this.total,
  });

  PurchaseTaxSplitDetail.fromJson(Map<String, dynamic> json) {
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
    if (json["party"] is String) {
      party = json["party"];
    }
    if (json["mop"] is String) {
      mop = json["mop"];
    }
    if (json["gstin"] is String) {
      gstin = json["gstin"];
    }
    if (json["amount0"] is num) {
      amount0 = json["amount0"];
    }
    if (json["sgst0"] is num) {
      sgst0 = json["sgst0"];
    }
    if (json["cgst0"] is num) {
      cgst0 = json["cgst0"];
    }
    if (json["amount1"] is num) {
      amount1 = json["amount1"];
    }
    if (json["sgst1"] is num) {
      sgst1 = json["sgst1"];
    }
    if (json["cgst1"] is num) {
      cgst1 = json["cgst1"];
    }
    if (json["amount3"] is num) {
      amount3 = json["amount3"];
    }
    if (json["sgst3"] is num) {
      sgst3 = json["sgst3"];
    }
    if (json["cgst3"] is num) {
      cgst3 = json["cgst3"];
    }
    if (json["amount5"] is num) {
      amount5 = json["amount5"];
    }
    if (json["sgst5"] is num) {
      sgst5 = json["sgst5"];
    }
    if (json["cgst5"] is num) {
      cgst5 = json["cgst5"];
    }
    if (json["amount12"] is num) {
      amount12 = json["amount12"];
    }
    if (json["sgst12"] is num) {
      sgst12 = json["sgst12"];
    }
    if (json["cgst12"] is num) {
      cgst12 = json["cgst12"];
    }
    if (json["amount18"] is num) {
      amount18 = json["amount18"];
    }
    if (json["sgst18"] is num) {
      sgst18 = json["sgst18"];
    }
    if (json["cgst18"] is num) {
      cgst18 = json["cgst18"];
    }
    if (json["amount40"] is num) {
      amount40 = json["amount40"];
    }
    if (json["sgst40"] is num) {
      sgst40 = json["sgst40"];
    }
    if (json["cgst40"] is num) {
      cgst40 = json["cgst40"];
    }
    if (json["cashDiscount"] is num) {
      cashDiscount = json["cashDiscount"];
    }
    if (json["roundOff"] is num) {
      roundOff = json["roundOff"];
    }
    if (json["total"] is num) {
      total = json["total"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["no"] = no;
    data["invoiceDate"] = invoiceDate;
    data["invoiceType"] = invoiceType;
    data["invoiceNo"] = invoiceNo;
    data["party"] = party;
    data["mop"] = mop;
    data["gstin"] = gstin;
    data["amount0"] = amount0;
    data["sgst0"] = sgst0;
    data["cgst0"] = cgst0;
    data["amount1"] = amount1;
    data["sgst1"] = sgst1;
    data["cgst1"] = cgst1;
    data["amount3"] = amount3;
    data["sgst3"] = sgst3;
    data["cgst3"] = cgst3;
    data["amount5"] = amount5;
    data["sgst5"] = sgst5;
    data["cgst5"] = cgst5;
    data["amount12"] = amount12;
    data["sgst12"] = sgst12;
    data["cgst12"] = cgst12;
    data["amount18"] = amount18;
    data["sgst18"] = sgst18;
    data["cgst18"] = cgst18;
    data["amount40"] = amount40;
    data["sgst40"] = sgst40;
    data["cgst40"] = cgst40;
    data["cashDiscount"] = cashDiscount;
    data["roundOff"] = roundOff;
    data["total"] = total;
    return data;
  }

  // Helper getters for calculated values
  num get taxableAmount =>
      (amount0 ?? 0) +
      (amount1 ?? 0) +
      (amount3 ?? 0) +
      (amount5 ?? 0) +
      (amount12 ?? 0) +
      (amount18 ?? 0) +
      (amount40 ?? 0);

  num get taxAmount =>
      (sgst0 ?? 0) +
      (cgst0 ?? 0) +
      (sgst1 ?? 0) +
      (cgst1 ?? 0) +
      (sgst3 ?? 0) +
      (cgst3 ?? 0) +
      (sgst5 ?? 0) +
      (cgst5 ?? 0) +
      (sgst12 ?? 0) +
      (cgst12 ?? 0) +
      (sgst18 ?? 0) +
      (cgst18 ?? 0) +
      (sgst40 ?? 0) +
      (cgst40 ?? 0);

  num get totalAmount => total ?? 0;
}

class PurchaseTaxSplitTotal {
  num? amount0;
  num? sgst0;
  num? cgst0;
  num? amount1;
  num? sgst1;
  num? cgst1;
  num? amount3;
  num? sgst3;
  num? cgst3;
  num? amount5;
  num? sgst5;
  num? cgst5;
  num? amount12;
  num? sgst12;
  num? cgst12;
  num? amount18;
  num? sgst18;
  num? cgst18;
  num? amount40;
  num? sgst40;
  num? cgst40;
  num? cashDiscount;
  num? roundOff;
  num? total;

  PurchaseTaxSplitTotal({
    this.amount0,
    this.sgst0,
    this.cgst0,
    this.amount1,
    this.sgst1,
    this.cgst1,
    this.amount3,
    this.sgst3,
    this.cgst3,
    this.amount5,
    this.sgst5,
    this.cgst5,
    this.amount12,
    this.sgst12,
    this.cgst12,
    this.amount18,
    this.sgst18,
    this.cgst18,
    this.amount40,
    this.sgst40,
    this.cgst40,
    this.cashDiscount,
    this.roundOff,
    this.total,
  });

  PurchaseTaxSplitTotal.fromJson(Map<String, dynamic> json) {
    if (json["amount0"] is num) {
      amount0 = json["amount0"];
    }
    if (json["sgst0"] is num) {
      sgst0 = json["sgst0"];
    }
    if (json["cgst0"] is num) {
      cgst0 = json["cgst0"];
    }
    if (json["amount1"] is num) {
      amount1 = json["amount1"];
    }
    if (json["sgst1"] is num) {
      sgst1 = json["sgst1"];
    }
    if (json["cgst1"] is num) {
      cgst1 = json["cgst1"];
    }
    if (json["amount3"] is num) {
      amount3 = json["amount3"];
    }
    if (json["sgst3"] is num) {
      sgst3 = json["sgst3"];
    }
    if (json["cgst3"] is num) {
      cgst3 = json["cgst3"];
    }
    if (json["amount5"] is num) {
      amount5 = json["amount5"];
    }
    if (json["sgst5"] is num) {
      sgst5 = json["sgst5"];
    }
    if (json["cgst5"] is num) {
      cgst5 = json["cgst5"];
    }
    if (json["amount12"] is num) {
      amount12 = json["amount12"];
    }
    if (json["sgst12"] is num) {
      sgst12 = json["sgst12"];
    }
    if (json["cgst12"] is num) {
      cgst12 = json["cgst12"];
    }
    if (json["amount18"] is num) {
      amount18 = json["amount18"];
    }
    if (json["sgst18"] is num) {
      sgst18 = json["sgst18"];
    }
    if (json["cgst18"] is num) {
      cgst18 = json["cgst18"];
    }
    if (json["amount40"] is num) {
      amount40 = json["amount40"];
    }
    if (json["sgst40"] is num) {
      sgst40 = json["sgst40"];
    }
    if (json["cgst40"] is num) {
      cgst40 = json["cgst40"];
    }
    if (json["cashDiscount"] is num) {
      cashDiscount = json["cashDiscount"];
    }
    if (json["roundOff"] is num) {
      roundOff = json["roundOff"];
    }
    if (json["total"] is num) {
      total = json["total"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["amount0"] = amount0;
    data["sgst0"] = sgst0;
    data["cgst0"] = cgst0;
    data["amount1"] = amount1;
    data["sgst1"] = sgst1;
    data["cgst1"] = cgst1;
    data["amount3"] = amount3;
    data["sgst3"] = sgst3;
    data["cgst3"] = cgst3;
    data["amount5"] = amount5;
    data["sgst5"] = sgst5;
    data["cgst5"] = cgst5;
    data["amount12"] = amount12;
    data["sgst12"] = sgst12;
    data["cgst12"] = cgst12;
    data["amount18"] = amount18;
    data["sgst18"] = sgst18;
    data["cgst18"] = cgst18;
    data["amount40"] = amount40;
    data["sgst40"] = sgst40;
    data["cgst40"] = cgst40;
    data["cashDiscount"] = cashDiscount;
    data["roundOff"] = roundOff;
    data["total"] = total;
    return data;
  }

  // Helper getters for calculated values
  num get totalTaxableAmount =>
      (amount0 ?? 0) +
      (amount1 ?? 0) +
      (amount3 ?? 0) +
      (amount5 ?? 0) +
      (amount12 ?? 0) +
      (amount18 ?? 0) +
      (amount40 ?? 0);

  num get totalTaxAmount =>
      (sgst0 ?? 0) +
      (cgst0 ?? 0) +
      (sgst1 ?? 0) +
      (cgst1 ?? 0) +
      (sgst3 ?? 0) +
      (cgst3 ?? 0) +
      (sgst5 ?? 0) +
      (cgst5 ?? 0) +
      (sgst12 ?? 0) +
      (cgst12 ?? 0) +
      (sgst18 ?? 0) +
      (cgst18 ?? 0) +
      (sgst40 ?? 0) +
      (cgst40 ?? 0);

  num get totalAmount => total ?? 0;
}
