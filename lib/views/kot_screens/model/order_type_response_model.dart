class OrderTypeResponseModel {
  int? id;
  String? name;
  bool? isActive;
  int? sortOrder;

  OrderTypeResponseModel({this.id, this.name, this.isActive, this.sortOrder});

  OrderTypeResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["name"] is String) {
      name = json["name"];
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["sortOrder"] is num) {
      sortOrder = (json["sortOrder"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["name"] = name;
    data["isActive"] = isActive;
    data["sortOrder"] = sortOrder;
    return data;
  }
}
