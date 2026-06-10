class CustomerAreaResponseModel {
  int? id;
  String? areaName;

  CustomerAreaResponseModel({this.id, this.areaName});

  CustomerAreaResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["areaName"] is String) {
      areaName = json["areaName"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["areaName"] = areaName;
    return data;
  }
}
