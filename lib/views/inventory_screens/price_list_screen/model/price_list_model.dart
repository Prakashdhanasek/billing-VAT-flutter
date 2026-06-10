class PriceListItem {
  final int id;
  final int branchId;
  final String priceListName;
  final String adjustmentType;
  final double adjustmentValue;
  final String priceListType;
  final String baseValue;
  final String baseValueType;
  final String createdAt;

  PriceListItem({
    required this.id,
    required this.branchId,
    required this.priceListName,
    required this.adjustmentType,
    required this.adjustmentValue,
    required this.priceListType,
    required this.baseValue,
    required this.baseValueType,
    required this.createdAt,
  });

  factory PriceListItem.fromJson(Map<String, dynamic> json) {
    return PriceListItem(
      id: (json['id'] as num).toInt(),
      branchId: (json['branchId'] as num).toInt(),
      priceListName: json['priceListName'] as String? ?? '',
      adjustmentType: json['adjustmentType'] as String? ?? '',
      adjustmentValue: (json['adjustmentValue'] as num?)?.toDouble() ?? 0,
      priceListType: json['priceListType'] as String? ?? '',
      baseValue: json['baseValue'] as String? ?? '',
      baseValueType: json['baseValueType'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  static List<PriceListItem> fromJsonList(List<dynamic> jsonList) {
    return jsonList.map((e) => PriceListItem.fromJson(e as Map<String, dynamic>)).toList();
  }
}
