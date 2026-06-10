class KotPrinterListResponseModel {
  int? id;
  String? name;
  String? address;
  String? connectionType;
  String? paperSize;
  bool? autoCut;
  int? printDensity;
  int? branchId;
  bool? isActive;
  List<AssignedCategory>? assignedCategories;
  bool? isDefault;
  bool? isKot;
  bool? isPrintAll;
  bool? isCash;

  KotPrinterListResponseModel({
    this.id,
    this.name,
    this.address,
    this.connectionType,
    this.paperSize,
    this.autoCut,
    this.printDensity,
    this.branchId,
    this.isActive,
    this.assignedCategories,
    this.isDefault,
    this.isKot,
    this.isPrintAll,
    this.isCash,
  });

  factory KotPrinterListResponseModel.fromJson(Map<String, dynamic> json) {
    return KotPrinterListResponseModel(
      id: json['id'] is num ? (json['id'] as num).toInt() : null,
      name: json['name'] as String?,
      address: json['address'] as String?,
      connectionType: json['connectionType'] as String?,
      paperSize: json['paperSize'] as String?,
      autoCut: json['autoCut'] as bool?,
      printDensity: json['printDensity'] is num
          ? (json['printDensity'] as num).toInt()
          : null,
      branchId: json['branchId'] is num
          ? (json['branchId'] as num).toInt()
          : null,
      isActive: json['isActive'] as bool?,
      assignedCategories: json['assignedCategories'] is List
          ? (json['assignedCategories'] as List)
              .whereType<Map<String, dynamic>>()
              .map((e) => AssignedCategory.fromJson(e))
              .toList()
          : null,
      isDefault: json['isDefault'] as bool?,
      isKot: json['isKot'] as bool?,
      isPrintAll: json['isPrintAll'] as bool?,
      isCash: json['isCash'] as bool?,
    );
  }

  static List<KotPrinterListResponseModel> fromJsonList(List<dynamic> list) {
    return list
        .whereType<Map<String, dynamic>>()
        .map((e) => KotPrinterListResponseModel.fromJson(e))
        .toList();
  }
}

class AssignedCategory {
  int? categoryId;
  String? categoryName;

  AssignedCategory({this.categoryId, this.categoryName});

  factory AssignedCategory.fromJson(Map<String, dynamic> json) {
    return AssignedCategory(
      categoryId: json['categoryId'] is num
          ? (json['categoryId'] as num).toInt()
          : null,
      categoryName: json['categoryName'] as String?,
    );
  }
}
