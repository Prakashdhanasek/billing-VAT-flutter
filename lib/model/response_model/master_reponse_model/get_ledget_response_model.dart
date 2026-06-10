
class GetLedgerResponseModel {
  int? id;
  String? ledgerCode;
  String? title;
  int? accountGroupId;
  String? accountGroupName;
  int? storeId;
  String? storeName;
  int? branchId;
  String? branchName;

  GetLedgerResponseModel({this.id, this.ledgerCode, this.title, this.accountGroupId, this.accountGroupName, this.storeId, this.storeName, this.branchId, this.branchName});

  GetLedgerResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["id"] is int) {
      id = json["id"];
    }
     if(json["ledgerCode"] is String) {
      ledgerCode = json["ledgerCode"];
    }

    if(json["title"] is String) {
      title = json["title"];
    }
    if(json["accountGroupId"] is int) {
      accountGroupId = json["accountGroupId"];
    }
    if(json["accountGroupName"] is String) {
      accountGroupName = json["accountGroupName"];
    }
    if(json["storeId"] is int) {
      storeId = json["storeId"];
    }
    if(json["storeName"] is String) {
      storeName = json["storeName"];
    }
    if(json["branchId"] is int) {
      branchId = json["branchId"];
    }
    if(json["branchName"] is String) {
      branchName = json["branchName"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["ledgerCode"] = ledgerCode;
    _data["title"] = title;
    _data["accountGroupId"] = accountGroupId;
    _data["accountGroupName"] = accountGroupName;
    _data["storeId"] = storeId;
    _data["storeName"] = storeName;
    _data["branchId"] = branchId;
    _data["branchName"] = branchName;
    return _data;
  }
}