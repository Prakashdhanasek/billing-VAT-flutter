class GetSalesRegisterModel {
  final String? fromDate;
  final String? toDate;
  final int? branchId;
  final int? customerId;
  final List<SalesRegisterDetail>? details;
  final SalesRegisterTotal? total;

  GetSalesRegisterModel({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.customerId,
    this.details,
    this.total,
  });

  factory GetSalesRegisterModel.fromJson(Map<String, dynamic> json) {
    return GetSalesRegisterModel(
      fromDate: json['fromDate'] as String?,
      toDate: json['toDate'] as String?,
      branchId: json['branchId'] as int?,
      customerId: json['customerId'] as int?,
      details: (json['details'] as List<dynamic>?)
          ?.map((e) => SalesRegisterDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] != null
          ? SalesRegisterTotal.fromJson(json['total'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fromDate': fromDate,
      'toDate': toDate,
      'branchId': branchId,
      'customerId': customerId,
      'details': details?.map((e) => e.toJson()).toList(),
      'total': total?.toJson(),
    };
  }
}

class SalesRegisterDetail {
  final int? no;
  final String? invoiceDate;
  final String? invoiceNo;
  final String? refNo;
  final String? party;
  final String? narration;
  final String? gstin;
  final double? taxableAmount;
  final double? taxAmount;
  final double? totalAmount;

  SalesRegisterDetail({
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

  factory SalesRegisterDetail.fromJson(Map<String, dynamic> json) {
    return SalesRegisterDetail(
      no: json['no'] as int?,
      invoiceDate: json['invoiceDate'] as String?,
      invoiceNo: json['invoiceNo'] as String?,
      refNo: json['refNo'] as String?,
      party: json['party'] as String?,
      narration: json['narration'] as String?,
      gstin: json['gstin'] as String?,
      taxableAmount: (json['taxableAmount'] as num?)?.toDouble(),
      taxAmount: (json['taxAmount'] as num?)?.toDouble(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'no': no,
      'invoiceDate': invoiceDate,
      'invoiceNo': invoiceNo,
      'refNo': refNo,
      'party': party,
      'narration': narration,
      'gstin': gstin,
      'taxableAmount': taxableAmount,
      'taxAmount': taxAmount,
      'totalAmount': totalAmount,
    };
  }
}

class SalesRegisterTotal {
  final double? totalTaxableAmount;
  final double? totalTaxAmount;
  final double? totalAmount;

  SalesRegisterTotal({
    this.totalTaxableAmount,
    this.totalTaxAmount,
    this.totalAmount,
  });

  factory SalesRegisterTotal.fromJson(Map<String, dynamic> json) {
    return SalesRegisterTotal(
      totalTaxableAmount: (json['totalTaxableAmount'] as num?)?.toDouble(),
      totalTaxAmount: (json['totalTaxAmount'] as num?)?.toDouble(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalTaxableAmount': totalTaxableAmount,
      'totalTaxAmount': totalTaxAmount,
      'totalAmount': totalAmount,
    };
  }
}
