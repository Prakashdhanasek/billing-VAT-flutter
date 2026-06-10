import 'dart:convert';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';

PosCategoryItemsResponse posCategoryItemsResponseFromJson(String str) =>
    PosCategoryItemsResponse.fromJson(json.decode(str));

String posCategoryItemsResponseToJson(PosCategoryItemsResponse data) =>
    json.encode(data.toJson());

class PosCategoryItemsResponse {
  List<Items>? data;
  int? page;
  int? pageSize;
  int? totalCount;
  int? totalPages;
  bool? hasNextPage;
  bool? hasPreviousPage;

  PosCategoryItemsResponse({
    this.data,
    this.page,
    this.pageSize,
    this.totalCount,
    this.totalPages,
    this.hasNextPage,
    this.hasPreviousPage,
  });

  PosCategoryItemsResponse.fromJson(Map<String, dynamic> json) {
    if (json["data"] is List) {
      data = (json["data"] as List).map((e) => Items.fromJson(e)).toList();
    }
    if (json["page"] is num) {
      page = (json["page"] as num).toInt();
    }
    if (json["pageSize"] is num) {
      pageSize = (json["pageSize"] as num).toInt();
    }
    if (json["totalCount"] is num) {
      totalCount = (json["totalCount"] as num).toInt();
    }
    if (json["totalPages"] is num) {
      totalPages = (json["totalPages"] as num).toInt();
    }
    if (json["hasNextPage"] is bool) {
      hasNextPage = json["hasNextPage"];
    }
    if (json["hasPreviousPage"] is bool) {
      hasPreviousPage = json["hasPreviousPage"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (this.data != null) {
      data["data"] = this.data!.map((e) => e.toJson()).toList();
    }
    data["page"] = page;
    data["pageSize"] = pageSize;
    data["totalCount"] = totalCount;
    data["totalPages"] = totalPages;
    data["hasNextPage"] = hasNextPage;
    data["hasPreviousPage"] = hasPreviousPage;
    return data;
  }
}
