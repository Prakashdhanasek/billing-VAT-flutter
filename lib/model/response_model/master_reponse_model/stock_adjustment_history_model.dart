class StockAdjustmentHistoryModel {
  final bool? success;
  final List<StockAdjustmentHistoryItem>? data;

  StockAdjustmentHistoryModel({this.success, this.data});

  factory StockAdjustmentHistoryModel.fromJson(Map<String, dynamic> json) {
    return StockAdjustmentHistoryModel(
      success: json['success'] as bool?,
      data: (json['data'] as List<dynamic>?)
          ?.map((e) => StockAdjustmentHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class StockAdjustmentHistoryItem {
  final int? id;
  final String? stockAdjustmentCode;
  final String? itemName;
  final String? itemCode;
  final num? currentStock;
  final num? adjustmentStock;
  final num? changeStock;
  final String? operation;
  final String? reason;
  final String? adjustmentDate;

  StockAdjustmentHistoryItem({
    this.id,
    this.stockAdjustmentCode,
    this.itemName,
    this.itemCode,
    this.currentStock,
    this.adjustmentStock,
    this.changeStock,
    this.operation,
    this.reason,
    this.adjustmentDate,
  });

  factory StockAdjustmentHistoryItem.fromJson(Map<String, dynamic> json) {
    return StockAdjustmentHistoryItem(
      id: json['id'] as int?,
      stockAdjustmentCode: json['stockAdjustmentCode']?.toString(),
      itemName: json['itemName']?.toString(),
      itemCode: json['itemCode']?.toString(),
      currentStock: json['currentStock'] as num?,
      adjustmentStock: json['adjustmentStock'] as num?,
      changeStock: json['changeStock'] as num?,
      operation: json['operation']?.toString(),
      reason: json['reason']?.toString(),
      adjustmentDate: json['adjustmentDate']?.toString(),
    );
  }
}
