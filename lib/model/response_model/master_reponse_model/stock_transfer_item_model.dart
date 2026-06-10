class StockTransferItemModel {
  final int itemId;
  final String? itemCode;
  final String? itemName;
  final String? barcode;
  final String? categoryName;
  final num stock;
  final num purchaseRate;
  final String? unit;
  final List<StockTransferVariant> variants;

  StockTransferItemModel({
    required this.itemId,
    this.itemCode,
    this.itemName,
    this.barcode,
    this.categoryName,
    required this.stock,
    required this.purchaseRate,
    this.unit,
    required this.variants,
  });

  factory StockTransferItemModel.fromJson(Map<String, dynamic> json) {
    return StockTransferItemModel(
      itemId: (json['itemId'] as num).toInt(),
      itemCode: json['itemCode'] as String?,
      itemName: json['itemName'] as String?,
      barcode: json['barcode'] as String?,
      categoryName: json['categoryName'] as String?,
      stock: (json['stock'] as num?) ?? 0,
      purchaseRate: (json['purchaseRate'] as num?) ?? 0,
      unit: json['unit'] as String?,
      variants: (json['variants'] as List<dynamic>?)
              ?.map((v) => StockTransferVariant.fromJson(v as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class StockTransferVariant {
  final int? variantId;
  final String? variantName;
  final num stock;
  final num purchaseRate;

  StockTransferVariant({
    this.variantId,
    this.variantName,
    required this.stock,
    required this.purchaseRate,
  });

  factory StockTransferVariant.fromJson(Map<String, dynamic> json) {
    return StockTransferVariant(
      variantId: json['variantId'] != null ? (json['variantId'] as num).toInt() : null,
      variantName: (json['name'] ?? json['variantName']) as String?,
      stock: (json['stock'] as num?) ?? 0,
      purchaseRate: (json['purchaseRate'] as num?) ?? 0,
    );
  }
}

class StockTransferItemsResponse {
  final List<StockTransferItemModel> data;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  StockTransferItemsResponse({
    required this.data,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory StockTransferItemsResponse.fromJson(Map<String, dynamic> json) {
    return StockTransferItemsResponse(
      data: (json['data'] as List<dynamic>?)
              ?.map((e) => StockTransferItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      hasNextPage: (json['hasNextPage'] as bool?) ?? false,
      hasPreviousPage: (json['hasPreviousPage'] as bool?) ?? false,
    );
  }
}
