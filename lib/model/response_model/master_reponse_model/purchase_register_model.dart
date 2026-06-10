class PurchaseRegisterResponseModel {
  String? fromDate;
  String? toDate;
  int? branchId;
  int? vendorId;
  List<PurchaseRegisterDetail>? details;
  PurchaseRegisterTotal? total;

  PurchaseRegisterResponseModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.vendorId,
    this.details,
    this.total,
  });

  PurchaseRegisterResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["fromDate"] is String) {
      fromDate = json["fromDate"];
    }
    if (json["toDate"] is String) {
      toDate = json["toDate"];
    }
    if (json["branchId"] is int) {
      branchId = json["branchId"];
    }
    if (json["vendorId"] is int) {
      vendorId = json["vendorId"];
    }
    if (json["details"] is List) {
      details = (json["details"] as List)
          .map((e) => PurchaseRegisterDetail.fromJson(e))
          .toList();
    }
    if (json["total"] is Map) {
      total = PurchaseRegisterTotal.fromJson(json["total"]);
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["fromDate"] = fromDate;
    data["toDate"] = toDate;
    data["branchId"] = branchId;
    data["vendorId"] = vendorId;
    if (details != null) {
      data["details"] = details!.map((e) => e.toJson()).toList();
    }
    if (total != null) {
      data["total"] = total!.toJson();
    }
    return data;
  }
}

class PurchaseRegisterDetail {
  int? no;
  String? invoiceDate;
  String? invoiceNo;
  String? refNo;
  String? party;
  String? narration;
  String? gstin;
  num? taxableAmount;
  num? taxAmount;
  num? totalAmount;

  PurchaseRegisterDetail({
    this.no,
    this.invoiceDate,
    this.invoiceNo,
    this.refNo,
    this.party,
    this.narration,
    this.gstin,
    this.taxableAmount,
    this.taxAmount,
    this.totalAmount,
  });

  PurchaseRegisterDetail.fromJson(Map<String, dynamic> json) {
    if (json["no"] is int) {
      no = json["no"];
    }
    if (json["invoiceDate"] is String) {
      invoiceDate = json["invoiceDate"];
    }
    if (json["invoiceNo"] is String) {
      invoiceNo = json["invoiceNo"];
    }
    if (json["refNo"] is String) {
      refNo = json["refNo"];
    }
    if (json["party"] is String) {
      party = json["party"];
    }
    if (json["narration"] is String) {
      narration = json["narration"];
    }
    if (json["gstin"] is String) {
      gstin = json["gstin"];
    }
    if (json["taxableAmount"] is num) {
      taxableAmount = json["taxableAmount"];
    }
    if (json["taxAmount"] is num) {
      taxAmount = json["taxAmount"];
    }
    if (json["totalAmount"] is num) {
      totalAmount = json["totalAmount"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["no"] = no;
    data["invoiceDate"] = invoiceDate;
    data["invoiceNo"] = invoiceNo;
    data["refNo"] = refNo;
    data["party"] = party;
    data["narration"] = narration;
    data["gstin"] = gstin;
    data["taxableAmount"] = taxableAmount;
    data["taxAmount"] = taxAmount;
    data["totalAmount"] = totalAmount;
    return data;
  }
}

class PurchaseRegisterTotal {
  num? totalTaxableAmount;
  num? totalTaxAmount;
  num? totalAmount;

  PurchaseRegisterTotal({
    this.totalTaxableAmount,
    this.totalTaxAmount,
    this.totalAmount,
  });

  PurchaseRegisterTotal.fromJson(Map<String, dynamic> json) {
    if (json["totalTaxableAmount"] is num) {
      totalTaxableAmount = json["totalTaxableAmount"];
    }
    if (json["totalTaxAmount"] is num) {
      totalTaxAmount = json["totalTaxAmount"];
    }
    if (json["totalAmount"] is num) {
      totalAmount = json["totalAmount"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["totalTaxableAmount"] = totalTaxableAmount;
    data["totalTaxAmount"] = totalTaxAmount;
    data["totalAmount"] = totalAmount;
    return data;
  }
}
