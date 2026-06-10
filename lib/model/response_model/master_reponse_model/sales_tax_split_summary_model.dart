class SalesTaxSplitSummaryResponseModel {
  String? fromDate;
  String? toDate;
  int? branchId;
  List<SalesTaxSplitSummaryDetail>? details;
  SalesTaxSplitSummaryTotal? total;

  SalesTaxSplitSummaryResponseModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.details,
    this.total,
  });

  SalesTaxSplitSummaryResponseModel.fromJson(Map<String, dynamic> json) {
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
          .map((e) => SalesTaxSplitSummaryDetail.fromJson(e))
          .toList();
    }
    if (json["total"] is Map) {
      total = SalesTaxSplitSummaryTotal.fromJson(
          json["total"] as Map<String, dynamic>);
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

class SalesTaxSplitSummaryDetail {
  int? no;
  String? invoiceDate;
  String? invoiceNo;
  String? invoiceType;
  num? amount0;
  num? gst0;
  num? amount5;
  num? gst5;
  num? amount12;
  num? gst12;
  num? amount18;
  num? gst18;
  num? amount40;
  num? gst40;

  SalesTaxSplitSummaryDetail({
    this.no,
    this.invoiceDate,
    this.invoiceNo,
    this.invoiceType,
    this.amount0,
    this.gst0,
    this.amount5,
    this.gst5,
    this.amount12,
    this.gst12,
    this.amount18,
    this.gst18,
    this.amount40,
    this.gst40,
  });

  SalesTaxSplitSummaryDetail.fromJson(Map<String, dynamic> json) {
    if (json["no"] is int) no = json["no"];
    if (json["invoiceDate"] is String) invoiceDate = json["invoiceDate"];
    if (json["invoiceNo"] is String) invoiceNo = json["invoiceNo"];
    if (json["invoiceType"] is String) invoiceType = json["invoiceType"];
    if (json["amount0"] is num) amount0 = json["amount0"];
    if (json["gst0"] is num) gst0 = json["gst0"];
    if (json["amount5"] is num) amount5 = json["amount5"];
    if (json["gst5"] is num) gst5 = json["gst5"];
    if (json["amount12"] is num) amount12 = json["amount12"];
    if (json["gst12"] is num) gst12 = json["gst12"];
    if (json["amount18"] is num) amount18 = json["amount18"];
    if (json["gst18"] is num) gst18 = json["gst18"];
    if (json["amount40"] is num) amount40 = json["amount40"];
    if (json["gst40"] is num) gst40 = json["gst40"];
  }

  Map<String, dynamic> toJson() {
    return {
      "no": no,
      "invoiceDate": invoiceDate,
      "invoiceNo": invoiceNo,
      "invoiceType": invoiceType,
      "amount0": amount0,
      "gst0": gst0,
      "amount5": amount5,
      "gst5": gst5,
      "amount12": amount12,
      "gst12": gst12,
      "amount18": amount18,
      "gst18": gst18,
      "amount40": amount40,
      "gst40": gst40,
    };
  }
}

class SalesTaxSplitSummaryTotal {
  num? amount0;
  num? gst0;
  num? amount5;
  num? gst5;
  num? amount12;
  num? gst12;
  num? amount18;
  num? gst18;
  num? amount40;
  num? gst40;

  SalesTaxSplitSummaryTotal({
    this.amount0,
    this.gst0,
    this.amount5,
    this.gst5,
    this.amount12,
    this.gst12,
    this.amount18,
    this.gst18,
    this.amount40,
    this.gst40,
  });

  SalesTaxSplitSummaryTotal.fromJson(Map<String, dynamic> json) {
    if (json["amount0"] is num) amount0 = json["amount0"];
    if (json["gst0"] is num) gst0 = json["gst0"];
    if (json["amount5"] is num) amount5 = json["amount5"];
    if (json["gst5"] is num) gst5 = json["gst5"];
    if (json["amount12"] is num) amount12 = json["amount12"];
    if (json["gst12"] is num) gst12 = json["gst12"];
    if (json["amount18"] is num) amount18 = json["amount18"];
    if (json["gst18"] is num) gst18 = json["gst18"];
    if (json["amount40"] is num) amount40 = json["amount40"];
    if (json["gst40"] is num) gst40 = json["gst40"];
  }

  Map<String, dynamic> toJson() {
    return {
      "amount0": amount0,
      "gst0": gst0,
      "amount5": amount5,
      "gst5": gst5,
      "amount12": amount12,
      "gst12": gst12,
      "amount18": amount18,
      "gst18": gst18,
      "amount40": amount40,
      "gst40": gst40,
    };
  }

  num get totalGst =>
      (gst0 ?? 0) + (gst5 ?? 0) + (gst12 ?? 0) + (gst18 ?? 0) + (gst40 ?? 0);

  num get totalAmount =>
      (amount0 ?? 0) +
      (amount5 ?? 0) +
      (amount12 ?? 0) +
      (amount18 ?? 0) +
      (amount40 ?? 0);
}
