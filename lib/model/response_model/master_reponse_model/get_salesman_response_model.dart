class GetSalesmanResponseModel {
  int? id;
  String? name;
  String? salesmanId;
  String? mobileNumber;
  String? email;
  int? totalSales;
  int? commission;

  GetSalesmanResponseModel({
    this.id,
    this.name,
    this.salesmanId,
    this.mobileNumber,
    this.email,
    this.totalSales,
    this.commission,
  });

  GetSalesmanResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["name"] is String) {
      name = json["name"];
    }
    if (json["salesmanId"] is String) {
      salesmanId = json["salesmanId"];
    }
    if (json["mobileNumber"] is String) {
      mobileNumber = json["mobileNumber"];
    }
    if (json["email"] is String) {
      email = json["email"];
    }
    if (json["totalSales"] is num) {
      totalSales = (json["totalSales"] as num).toInt();
    }
    if (json["commission"] is num) {
      commission = (json["commission"] as num).toInt();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["name"] = name;
    _data["salesmanId"] = salesmanId;
    _data["mobileNumber"] = mobileNumber;
    _data["email"] = email;
    _data["totalSales"] = totalSales;
    _data["commission"] = commission;
    return _data;
  }
}
