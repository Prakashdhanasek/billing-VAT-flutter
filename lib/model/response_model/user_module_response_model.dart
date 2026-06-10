class UserModuleResponseModel {
  int? id;
  String? userId;
  int? storeId;
  int? moduleId;
  String? moduleName;
  bool? isActive;
  String? assignedDate;

  UserModuleResponseModel({
    this.id,
    this.userId,
    this.storeId,
    this.moduleId,
    this.moduleName,
    this.isActive,
    this.assignedDate,
  });

  UserModuleResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["userId"] is String) {
      userId = json["userId"];
    }
    if (json["storeId"] is num) {
      storeId = (json["storeId"] as num).toInt();
    }
    if (json["moduleId"] is num) {
      moduleId = (json["moduleId"] as num).toInt();
    }
    if (json["moduleName"] is String) {
      moduleName = json["moduleName"];
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["assignedDate"] is String) {
      assignedDate = json["assignedDate"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["userId"] = userId;
    data["storeId"] = storeId;
    data["moduleId"] = moduleId;
    data["moduleName"] = moduleName;
    data["isActive"] = isActive;
    data["assignedDate"] = assignedDate;
    return data;
  }
}
