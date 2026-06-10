class BarcodeSetting {
  int? id;
  int? branchId;
  int? storeId;
  String? barcodePrefix;
  int? startingNumber;

  BarcodeSetting({
    this.id,
    this.branchId,
    this.storeId,
    this.barcodePrefix,
    this.startingNumber,
  });

  BarcodeSetting.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) id = (json["id"] as num).toInt();
    if (json["branchId"] is num) branchId = (json["branchId"] as num).toInt();
    if (json["storeId"] is num) storeId = (json["storeId"] as num).toInt();
    if (json["barcodePrefix"] is String) barcodePrefix = json["barcodePrefix"];
    if (json["startingNumber"] is num) startingNumber = (json["startingNumber"] as num).toInt();
  }

  Map<String, dynamic> toJson() {
    return {
      "barcodePrefix": barcodePrefix,
      "startingNumber": startingNumber,
    };
  }
}
