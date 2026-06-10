class StockTransferHistoryItemModel {
  final int id;
  final int fromItemId;
  final int? toItemId;
  final String? itemName;
  final String? itemCode;
  final int? variantId;
  final String? variantName;
  final num quantity;
  final num costRate;

  StockTransferHistoryItemModel({
    required this.id,
    required this.fromItemId,
    this.toItemId,
    this.itemName,
    this.itemCode,
    this.variantId,
    this.variantName,
    required this.quantity,
    required this.costRate,
  });

  factory StockTransferHistoryItemModel.fromJson(Map<String, dynamic> json) {
    return StockTransferHistoryItemModel(
      id: (json['id'] as num).toInt(),
      fromItemId: (json['fromItemId'] as num).toInt(),
      toItemId:
          json['toItemId'] != null ? (json['toItemId'] as num).toInt() : null,
      itemName: json['itemName'] as String?,
      itemCode: json['itemCode'] as String?,
      variantId:
          json['variantId'] != null ? (json['variantId'] as num).toInt() : null,
      variantName: json['variantName'] as String?,
      quantity: (json['quantity'] as num?) ?? 0,
      costRate: (json['costRate'] as num?) ?? 0,
    );
  }
}

class StockTransferHistoryModel {
  final int id;
  final String? transferNo;
  final int fromBranchId;
  final String? fromBranchName;
  final int toBranchId;
  final String? toBranchName;
  final String? transferDate;
  final String? remarks;
  final List<StockTransferHistoryItemModel> items;

  StockTransferHistoryModel({
    required this.id,
    this.transferNo,
    required this.fromBranchId,
    this.fromBranchName,
    required this.toBranchId,
    this.toBranchName,
    this.transferDate,
    this.remarks,
    required this.items,
  });

  factory StockTransferHistoryModel.fromJson(Map<String, dynamic> json) {
    return StockTransferHistoryModel(
      id: (json['id'] as num).toInt(),
      transferNo: json['transferNo'] as String?,
      fromBranchId: (json['fromBranchId'] as num).toInt(),
      fromBranchName: json['fromBranchName'] as String?,
      toBranchId: (json['toBranchId'] as num).toInt(),
      toBranchName: json['toBranchName'] as String?,
      transferDate: json['transferDate'] as String?,
      remarks: json['remarks'] as String?,
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => StockTransferHistoryItemModel.fromJson(
                  e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class StockTransferHistoryResponse {
  final List<StockTransferHistoryModel> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  StockTransferHistoryResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory StockTransferHistoryResponse.fromJson(Map<String, dynamic> json) {
    return StockTransferHistoryResponse(
      data: (json['data'] as List<dynamic>?)
              ?.map((e) => StockTransferHistoryModel.fromJson(
                  e as Map<String, dynamic>))
              .toList() ??
          [],
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      hasNextPage: json['hasNextPage'] as bool? ?? false,
      hasPreviousPage: json['hasPreviousPage'] as bool? ?? false,
    );
  }
}
