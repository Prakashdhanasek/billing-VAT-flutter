class DayEndClosingRequestModel {
  String? closingDate;
  int? branchId;
  int? transferLedgerId;
  num? nextDayOpeningBalance;
  String? notes;

  DayEndClosingRequestModel({
    this.closingDate,
    this.branchId,
    this.transferLedgerId,
    this.nextDayOpeningBalance,
    this.notes,
  });

  DayEndClosingRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["closingDate"] is String) {
      closingDate = json["closingDate"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["transferLedgerId"] is num) {
      transferLedgerId = (json["transferLedgerId"] as num).toInt();
    }
    if (json["nextDayOpeningBalance"] is num) {
      nextDayOpeningBalance = json["nextDayOpeningBalance"];
    }
    if (json["notes"] is String) {
      notes = json["notes"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["closingDate"] = closingDate;
    _data["branchId"] = branchId;
    _data["transferLedgerId"] = transferLedgerId;
    _data["nextDayOpeningBalance"] = nextDayOpeningBalance;
    _data["notes"] = notes;
    return _data;
  }
}
