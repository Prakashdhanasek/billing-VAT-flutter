class SalesItemSummaryRow {
  final String? itemCode;
  final String? itemName;
  final String? variantName;
  final String? category;
  final String? manufacturer;
  final num? price;
  final num? quantity;
  final num? totalAmount;

  SalesItemSummaryRow({
    this.itemCode,
    this.itemName,
    this.variantName,
    this.category,
    this.manufacturer,
    this.price,
    this.quantity,
    this.totalAmount,
  });

  factory SalesItemSummaryRow.fromJson(Map<String, dynamic> json) {
    return SalesItemSummaryRow(
      itemCode: json['itemCode']?.toString(),
      itemName: json['itemName']?.toString(),
      variantName: json['variantName']?.toString(),
      category: json['category']?.toString(),
      manufacturer: json['manufacturer']?.toString(),
      price: json['price'] as num?,
      quantity: json['quantity'] as num?,
      totalAmount: json['totalAmount'] as num?,
    );
  }
}

class SalesItemSummaryTotal {
  final num totalQuantity;
  final num totalAmount;

  SalesItemSummaryTotal({
    required this.totalQuantity,
    required this.totalAmount,
  });

  factory SalesItemSummaryTotal.fromJson(Map<String, dynamic> json) {
    return SalesItemSummaryTotal(
      totalQuantity: json['totalQuantity'] as num? ?? 0,
      totalAmount: json['totalAmount'] as num? ?? 0,
    );
  }
}

class SalesItemSummaryResponse {
  final List<SalesItemSummaryRow> items;
  final SalesItemSummaryTotal total;

  SalesItemSummaryResponse({
    required this.items,
    required this.total,
  });

  factory SalesItemSummaryResponse.fromJson(Map<String, dynamic> json) {
    final itemsList = (json['items'] as List<dynamic>? ?? [])
        .map((e) => SalesItemSummaryRow.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalObj = json['total'] != null
        ? SalesItemSummaryTotal.fromJson(json['total'] as Map<String, dynamic>)
        : SalesItemSummaryTotal(totalQuantity: 0, totalAmount: 0);
    return SalesItemSummaryResponse(items: itemsList, total: totalObj);
  }
}
