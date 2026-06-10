class SaveKotPrinterRequestModel {
  String? name;
  String? address;
  String? connectionType;
  String? paperSize;
  bool? autoCut;
  int? printDensity;
  int? branchId;
  List<int>? categoryIds;
  bool? isDefault;
  bool? isKot;
  bool? isPrintAll;
  bool? isCash;

  SaveKotPrinterRequestModel({
    this.name,
    this.address,
    this.connectionType,
    this.paperSize,
    this.autoCut,
    this.printDensity,
    this.branchId,
    this.categoryIds,
    this.isDefault,
    this.isKot,
    this.isPrintAll,
    this.isCash,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'connectionType': connectionType,
      'paperSize': paperSize,
      'autoCut': autoCut,
      'printDensity': printDensity,
      'branchId': branchId,
      'categoryIds': categoryIds,
      'isDefault': isDefault,
      'isKot': isKot,
      'isPrintAll': isPrintAll,
      'isCash': isCash,
    };
  }
}
