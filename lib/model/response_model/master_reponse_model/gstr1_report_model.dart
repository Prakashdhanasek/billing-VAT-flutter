// GSTR1 report model – covers all 4 billTypes: B2B, B2C, HSN-B2B, HSN-B2C
// B2B / B2C details share invoice-level fields; HSN variants share HSN-level fields.

class Gstr1Total {
  // B2B / B2C total
  num? taxableValue;
  num? integratedTax;
  num? centralTax;
  num? stateUTTax;
  num? cessAmount;
  num? totalTaxAmt;
  // HSN total (extra fields)
  num? totalQuantity;
  num? totalValue;

  Gstr1Total({
    this.taxableValue,
    this.integratedTax,
    this.centralTax,
    this.stateUTTax,
    this.cessAmount,
    this.totalTaxAmt,
    this.totalQuantity,
    this.totalValue,
  });

  Gstr1Total.fromJson(Map<String, dynamic> json) {
    if (json['taxableValue'] is num) taxableValue = json['taxableValue'];
    if (json['integratedTax'] is num) integratedTax = json['integratedTax'];
    if (json['centralTax'] is num) centralTax = json['centralTax'];
    if (json['stateUTTax'] is num) stateUTTax = json['stateUTTax'];
    if (json['cessAmount'] is num) cessAmount = json['cessAmount'];
    if (json['totalTaxAmt'] is num) totalTaxAmt = json['totalTaxAmt'];
    if (json['totalQuantity'] is num) totalQuantity = json['totalQuantity'];
    if (json['totalValue'] is num) totalValue = json['totalValue'];
  }

  Map<String, dynamic> toJson() => {
        'taxableValue': taxableValue,
        'integratedTax': integratedTax,
        'centralTax': centralTax,
        'stateUTTax': stateUTTax,
        'cessAmount': cessAmount,
        'totalTaxAmt': totalTaxAmt,
        'totalQuantity': totalQuantity,
        'totalValue': totalValue,
      };
}

class Gstr1ResponseModel {
  String? billType;
  String? fromDate;
  String? toDate;
  int? branchId;
  List<Gstr1Detail>? details;
  Gstr1Total? total;

  Gstr1ResponseModel({
    this.billType,
    this.fromDate,
    this.toDate,
    this.branchId,
    this.details,
    this.total,
  });

  Gstr1ResponseModel.fromJson(Map<String, dynamic> json) {
    if (json['billType'] is String) billType = json['billType'];
    if (json['fromDate'] is String) fromDate = json['fromDate'];
    if (json['toDate'] is String) toDate = json['toDate'];
    if (json['branchId'] is int) branchId = json['branchId'];
    if (json['details'] is List) {
      details = (json['details'] as List)
          .map((e) => Gstr1Detail.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['total'] is Map<String, dynamic>) {
      total = Gstr1Total.fromJson(json['total'] as Map<String, dynamic>);
    }
  }

  Map<String, dynamic> toJson() => {
        'billType': billType,
        'fromDate': fromDate,
        'toDate': toDate,
        'branchId': branchId,
        'details': details?.map((e) => e.toJson()).toList(),
        'total': total?.toJson(),
      };
}

class Gstr1Detail {
  int? no;

  // ── B2B / B2C shared ──
  String? invoiceNumber;
  String? invoiceDate;
  num? invoiceValue;
  String? invoiceType;
  String? placeOfSupply;
  num? rate;
  num? taxableValue;
  num? integratedTax;
  num? centralTax;
  num? stateUTTax;
  num? cessAmount;
  num? totalTaxAmt;
  String? eCommerceGSTIN;

  // ── B2B only ──
  String? gstin;
  String? receiverName;
  String? reverseCharge;

  // ── B2C only ──
  String? customerName;

  // ── HSN-B2B / HSN-B2C ──
  String? hsn;
  String? description;
  String? uqc;
  num? totalQuantity;
  num? totalValue;
  num? gstPercent;

  Gstr1Detail({
    this.no,
    this.invoiceNumber,
    this.invoiceDate,
    this.invoiceValue,
    this.invoiceType,
    this.placeOfSupply,
    this.rate,
    this.taxableValue,
    this.integratedTax,
    this.centralTax,
    this.stateUTTax,
    this.cessAmount,
    this.totalTaxAmt,
    this.eCommerceGSTIN,
    this.gstin,
    this.receiverName,
    this.reverseCharge,
    this.customerName,
    this.hsn,
    this.description,
    this.uqc,
    this.totalQuantity,
    this.totalValue,
    this.gstPercent,
  });

  Gstr1Detail.fromJson(Map<String, dynamic> json) {
    if (json['no'] is int) no = json['no'];
    if (json['invoiceNumber'] is String) invoiceNumber = json['invoiceNumber'];
    if (json['invoiceDate'] is String) invoiceDate = json['invoiceDate'];
    if (json['invoiceValue'] is num) invoiceValue = json['invoiceValue'];
    if (json['invoiceType'] is String) invoiceType = json['invoiceType'];
    if (json['placeOfSupply'] is String) placeOfSupply = json['placeOfSupply'];
    if (json['rate'] is num) rate = json['rate'];
    if (json['taxableValue'] is num) taxableValue = json['taxableValue'];
    if (json['integratedTax'] is num) integratedTax = json['integratedTax'];
    if (json['centralTax'] is num) centralTax = json['centralTax'];
    if (json['stateUTTax'] is num) stateUTTax = json['stateUTTax'];
    if (json['cessAmount'] is num) cessAmount = json['cessAmount'];
    if (json['totalTaxAmt'] is num) totalTaxAmt = json['totalTaxAmt'];
    if (json['eCommerceGSTIN'] is String) eCommerceGSTIN = json['eCommerceGSTIN'];
    if (json['gstin'] is String) gstin = json['gstin'];
    if (json['receiverName'] is String) receiverName = json['receiverName'];
    if (json['reverseCharge'] is String) reverseCharge = json['reverseCharge'];
    if (json['customerName'] is String) customerName = json['customerName'];
    if (json['hsn'] is String) hsn = json['hsn'];
    if (json['description'] is String) description = json['description'];
    if (json['uqc'] is String) uqc = json['uqc'];
    if (json['totalQuantity'] is num) totalQuantity = json['totalQuantity'];
    if (json['totalValue'] is num) totalValue = json['totalValue'];
    if (json['gstPercent'] is num) gstPercent = json['gstPercent'];
  }

  Map<String, dynamic> toJson() => {
        'no': no,
        'invoiceNumber': invoiceNumber,
        'invoiceDate': invoiceDate,
        'invoiceValue': invoiceValue,
        'invoiceType': invoiceType,
        'placeOfSupply': placeOfSupply,
        'rate': rate,
        'taxableValue': taxableValue,
        'integratedTax': integratedTax,
        'centralTax': centralTax,
        'stateUTTax': stateUTTax,
        'cessAmount': cessAmount,
        'totalTaxAmt': totalTaxAmt,
        'eCommerceGSTIN': eCommerceGSTIN,
        'gstin': gstin,
        'receiverName': receiverName,
        'reverseCharge': reverseCharge,
        'customerName': customerName,
        'hsn': hsn,
        'description': description,
        'uqc': uqc,
        'totalQuantity': totalQuantity,
        'totalValue': totalValue,
        'gstPercent': gstPercent,
      };
}
