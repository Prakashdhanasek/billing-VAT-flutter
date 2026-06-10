class ModuleResponseModel {
  int? id;
  String? moduleId;
  String? moduleName;
  bool? isActive;
  String? createdBy;
  String? updatedBy;
  String? createdDate;
  String? updatedDate;

  ModuleResponseModel({
    this.id,
    this.moduleId,
    this.moduleName,
    this.isActive,
    this.createdBy,
    this.updatedBy,
    this.createdDate,
    this.updatedDate,
  });

  ModuleResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["moduleId"] is String) {
      moduleId = json["moduleId"];
    }
    if (json["moduleName"] is String) {
      moduleName = json["moduleName"];
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["createdBy"] is String) {
      createdBy = json["createdBy"];
    }
    if (json["updatedBy"] is String) {
      updatedBy = json["updatedBy"];
    }
    if (json["createdDate"] is String) {
      createdDate = json["createdDate"];
    }
    if (json["updatedDate"] is String) {
      updatedDate = json["updatedDate"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["moduleId"] = moduleId;
    data["moduleName"] = moduleName;
    data["isActive"] = isActive;
    data["createdBy"] = createdBy;
    data["updatedBy"] = updatedBy;
    data["createdDate"] = createdDate;
    data["updatedDate"] = updatedDate;
    return data;
  }
}
