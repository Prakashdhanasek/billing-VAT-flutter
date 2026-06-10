class CustomerAreaRequestModel {
  String? areaName;

  CustomerAreaRequestModel({this.areaName});

  CustomerAreaRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["areaName"] is String) {
      areaName = json["areaName"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["areaName"] = areaName;
    return data;
  }
}
