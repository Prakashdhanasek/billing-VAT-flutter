class AddLedgerRequestModel {
  String? code;
  String? title;
  int? type;
  String? group;
  int? balance;

  AddLedgerRequestModel({
    this.code,
    this.title,
    this.type,
    this.group,
    this.balance,
  });

  AddLedgerRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["code"] is String) {
      code = json["code"];
    }
    if (json["title"] is String) {
      title = json["title"];
    }
    if (json["type"] is num) {
      type = (json["type"] as num).toInt();
    }
    if (json["group"] is String) {
      group = json["group"];
    }
    if (json["balance"] is num) {
      balance = (json["balance"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["code"] = code;
    _data["title"] = title;
    _data["type"] = type;
    _data["group"] = group;
    _data["balance"] = balance;
    return _data;
  }
}
