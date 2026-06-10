class BranchTableResponseModel {
  int? branchId;
  String? branchName;
  int? tableCount;
  List<BranchTable>? tables;

  BranchTableResponseModel({
    this.branchId,
    this.branchName,
    this.tableCount,
    this.tables,
  });

  BranchTableResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if (json["tableCount"] is num) {
      tableCount = (json["tableCount"] as num).toInt();
    }
    if (json["tables"] is List) {
      tables = (json["tables"] as List)
          .map((e) => BranchTable.fromJson(e))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["branchId"] = branchId;
    data["branchName"] = branchName;
    data["tableCount"] = tableCount;
    data["tables"] = tables?.map((e) => e.toJson()).toList();
    return data;
  }
}

class BranchTable {
  int? id;
  int? branchId;
  String? tableNo;
  String? tableName;
  String? tableType;

  BranchTable({
    this.id,
    this.branchId,
    this.tableNo,
    this.tableName,
    this.tableType,
  });

  BranchTable.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["tableNo"] is String) {
      tableNo = json["tableNo"];
    }
    if (json["tableName"] is String) {
      tableName = json["tableName"];
    }
    if (json["tableType"] is String) {
      tableType = json["tableType"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["branchId"] = branchId;
    data["tableNo"] = tableNo;
    data["tableName"] = tableName;
    data["tableType"] = tableType;
    return data;
  }
}
