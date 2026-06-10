class ImportHistoryResponseModel {
  int? id;
  String? branchIds;
  int? totalRows;
  int? imported;
  int? skipped;
  int? errors;
  String? source;
  String? fileName;
  String? importedAt;

  ImportHistoryResponseModel({
    this.id,
    this.branchIds,
    this.totalRows,
    this.imported,
    this.skipped,
    this.errors,
    this.source,
    this.fileName,
    this.importedAt,
  });

  ImportHistoryResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["branchIds"] is String) {
      branchIds = json["branchIds"];
    }
    if (json["totalRows"] is num) {
      totalRows = (json["totalRows"] as num).toInt();
    }
    if (json["imported"] is num) {
      imported = (json["imported"] as num).toInt();
    }
    if (json["skipped"] is num) {
      skipped = (json["skipped"] as num).toInt();
    }
    if (json["errors"] is num) {
      errors = (json["errors"] as num).toInt();
    }
    if (json["source"] is String) {
      source = json["source"];
    }
    if (json["fileName"] is String) {
      fileName = json["fileName"];
    }
    if (json["importedAt"] is String) {
      importedAt = json["importedAt"];
    }
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data["id"] = id;
    data["branchIds"] = branchIds;
    data["totalRows"] = totalRows;
    data["imported"] = imported;
    data["skipped"] = skipped;
    data["errors"] = errors;
    data["source"] = source;
    data["fileName"] = fileName;
    data["importedAt"] = importedAt;
    return data;
  }
}
