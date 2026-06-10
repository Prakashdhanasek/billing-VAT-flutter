
class CategoriesResponseModel {
  int? id;
  String? categoryName;

  CategoriesResponseModel({this.id, this.categoryName});

  CategoriesResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if(json["categoryName"] is String) {
      categoryName = json["categoryName"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["categoryName"] = categoryName;
    return _data;
  }
}