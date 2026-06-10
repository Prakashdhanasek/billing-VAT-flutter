import 'dart:convert';

List<PosCategory> posCategoryFromJson(String str) =>
    List<PosCategory>.from(json.decode(str).map((x) => PosCategory.fromJson(x)));

String posCategoryToJson(List<PosCategory> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class PosCategory {
  int? id;
  String? categoryCode;
  String? categoryName;
  int? itemCount;

  PosCategory({
    this.id,
    this.categoryCode,
    this.categoryName,
    this.itemCount,
  });

  PosCategory.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["categoryCode"] is String) {
      categoryCode = json["categoryCode"];
    }
    if (json["categoryName"] is String) {
      categoryName = json["categoryName"];
    }
    if (json["itemCount"] is num) {
      itemCount = (json["itemCount"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["categoryCode"] = categoryCode;
    data["categoryName"] = categoryName;
    data["itemCount"] = itemCount;
    return data;
  }

  static List<PosCategory> fromJsonList(List<dynamic> jsonList) {
    return jsonList.map((json) => PosCategory.fromJson(json)).toList();
  }
}
