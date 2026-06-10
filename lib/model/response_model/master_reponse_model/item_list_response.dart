import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';

/// Paginated response wrapper for Items list API
class ItemListResponse {
  final List<ItemsResponseModel> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  ItemListResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory ItemListResponse.fromJson(Map<String, dynamic> json) {
    return ItemListResponse(
      data: json["data"] == null
          ? []
          : List<ItemsResponseModel>.from(
              json["data"].map((x) => ItemsResponseModel.fromJson(x)),
            ),
      page: json["page"] ?? 1,
      pageSize: json["pageSize"] ?? 20,
      totalCount: json["totalCount"] ?? 0,
      totalPages: json["totalPages"] ?? 1,
      hasNextPage: json["hasNextPage"] ?? false,
      hasPreviousPage: json["hasPreviousPage"] ?? false,
    );
  }
}
