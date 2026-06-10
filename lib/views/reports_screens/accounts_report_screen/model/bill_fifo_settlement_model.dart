class BillFifoRow {
  String? vchType;
  String? vchDate;
  String? party;
  String? area;
  String? billNo;
  int? billAgeing;
  int? creditDays;
  int? delayDays;
  num? amountD;
  num? amountC;
  num? settledAmount;
  num? unsettledAmount;
  num? ledgerBalance;

  BillFifoRow({
    this.vchType,
    this.vchDate,
    this.party,
    this.area,
    this.billNo,
    this.billAgeing,
    this.creditDays,
    this.delayDays,
    this.amountD,
    this.amountC,
    this.settledAmount,
    this.unsettledAmount,
    this.ledgerBalance,
  });

  BillFifoRow.fromJson(Map<String, dynamic> json) {
    if (json['vchType'] is String) vchType = json['vchType'];
    if (json['vchDate'] is String) vchDate = json['vchDate'];
    if (json['party'] is String) party = json['party'];
    if (json['area'] is String) area = json['area'];
    if (json['billNo'] is String) billNo = json['billNo'];
    if (json['billAgeing'] is num) billAgeing = (json['billAgeing'] as num).toInt();
    if (json['creditDays'] is num) creditDays = (json['creditDays'] as num).toInt();
    if (json['delayDays'] is num) delayDays = (json['delayDays'] as num).toInt();
    if (json['amountD'] is num) amountD = json['amountD'];
    if (json['amountC'] is num) amountC = json['amountC'];
    if (json['settledAmount'] is num) settledAmount = json['settledAmount'];
    if (json['unsettledAmount'] is num) unsettledAmount = json['unsettledAmount'];
    if (json['ledgerBalance'] is num) ledgerBalance = json['ledgerBalance'];
  }

  Map<String, dynamic> toJson() => {
        'vchType': vchType,
        'vchDate': vchDate,
        'party': party,
        'area': area,
        'billNo': billNo,
        'billAgeing': billAgeing,
        'creditDays': creditDays,
        'delayDays': delayDays,
        'amountD': amountD,
        'amountC': amountC,
        'settledAmount': settledAmount,
        'unsettledAmount': unsettledAmount,
        'ledgerBalance': ledgerBalance,
      };
}

class BillFifoSettlementModel {
  String? partyName;
  num? totalDebit;
  num? totalCredit;
  num? totalSettled;
  num? totalUnsettled;
  List<BillFifoRow>? rows;

  BillFifoSettlementModel({
    this.partyName,
    this.totalDebit,
    this.totalCredit,
    this.totalSettled,
    this.totalUnsettled,
    this.rows,
  });

  BillFifoSettlementModel.fromJson(Map<String, dynamic> json) {
    if (json['partyName'] is String) partyName = json['partyName'];
    if (json['totalDebit'] is num) totalDebit = json['totalDebit'];
    if (json['totalCredit'] is num) totalCredit = json['totalCredit'];
    if (json['totalSettled'] is num) totalSettled = json['totalSettled'];
    if (json['totalUnsettled'] is num) totalUnsettled = json['totalUnsettled'];
    if (json['rows'] is List) {
      rows = (json['rows'] as List)
          .map((e) => BillFifoRow.fromJson(e as Map<String, dynamic>))
          .toList();
    }
  }

  Map<String, dynamic> toJson() => {
        'partyName': partyName,
        'totalDebit': totalDebit,
        'totalCredit': totalCredit,
        'totalSettled': totalSettled,
        'totalUnsettled': totalUnsettled,
        'rows': rows?.map((e) => e.toJson()).toList(),
      };
}
