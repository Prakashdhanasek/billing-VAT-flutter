// Variant model for item variants
class ItemVariant {
  String? name;
  double? multiplier;
  double? price;
  double? mrp;
  double? saleRate;
  double? purchaseRate;
  double? tax;
  double? stock;
  String? barcode;
  int? sortOrder;
  double? rentalRate;

  ItemVariant({
    this.name,
    this.multiplier,
    this.price,
    this.mrp,
    this.saleRate,
    this.purchaseRate,
    this.tax,
    this.stock,
    this.barcode,
    this.sortOrder,
    this.rentalRate,
  });

  ItemVariant.fromJson(Map<String, dynamic> json) {
    if (json["name"] is String) {
      name = json["name"];
    }
    if (json["multiplier"] is num) {
      multiplier = (json["multiplier"] as num).toDouble();
    }
    if (json["price"] is num) {
      price = (json["price"] as num).toDouble();
    }
    if (json["mrp"] is num) {
      mrp = (json["mrp"] as num).toDouble();
    }
    if (json["saleRate"] is num) {
      saleRate = (json["saleRate"] as num).toDouble();
    }
    if (json["purchaseRate"] is num) {
      purchaseRate = (json["purchaseRate"] as num).toDouble();
    }
    if (json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if (json["stock"] is num) {
      stock = (json["stock"] as num).toDouble();
    }
    if (json["barcode"] is String) {
      barcode = json["barcode"];
    }
    if (json["sortOrder"] is num) {
      sortOrder = (json["sortOrder"] as num).toInt();
    }
    if (json["rentalRate"] is num) {
      rentalRate = (json["rentalRate"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["name"] = name;
    data["multiplier"] = multiplier;
    data["price"] = price;
    data["mrp"] = mrp;
    data["saleRate"] = saleRate;
    data["purchaseRate"] = purchaseRate;
    data["tax"] = tax;
    data["stock"] = stock;
    data["barcode"] = barcode;
    data["sortOrder"] = sortOrder;
    data["rentalRate"] = rentalRate;
    return data;
  }
}

class AddItemsRequestModel {
  String? itemCode;
  String? barcode;
  String? itemName;
  String? hsnCode;
  String? sacCode;
  List<String>? regionalNames;
  int? categoryId;
  int? manufacturerId;
  int? itemClass;
  double? purchaseRate;
  double? salesRate;
  double? mrp;
  double? stock;
  double? tax;
  bool? salesInclusive;
  bool? purchaseInclusive;
  String? unit;
  double? netWeight;
  String? rack;
  String? image;
  bool? isActive;
  List<int>? branchIds;
  int? variantType;
  String? baseUnit;
  bool? hasVariants;
  List<ItemVariant>? variants;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;
  bool? alsoRental;
  double? rentalRate;

  AddItemsRequestModel({
    this.itemCode,
    this.barcode,
    this.itemName,
    this.hsnCode,
    this.sacCode,
    this.regionalNames,
    this.categoryId,
    this.manufacturerId,
    this.itemClass,
    this.purchaseRate,
    this.salesRate,
    this.mrp,
    this.stock,
    this.tax,
    this.salesInclusive,
    this.purchaseInclusive,
    this.unit,
    this.netWeight,
    this.rack,
    this.image,
    this.isActive,
    this.branchIds,
    this.variantType,
    this.baseUnit,
    this.hasVariants,
    this.variants,
    this.serialNumberAvailable,
    this.serialNumbers,
    this.alsoRental,
    this.rentalRate,
  });

  AddItemsRequestModel.fromJson(Map<String, dynamic> json) {
    if (json["itemCode"] is String) {
      itemCode = json["itemCode"];
    }
    if (json["barcode"] is String) {
      barcode = json["barcode"];
    }
    if (json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if (json["hsnCode"] is String) {
      hsnCode = json["hsnCode"];
    }
    if (json["sacCode"] is String) {
      sacCode = json["sacCode"];
    } else if (json["SACCode"] is String) {
      sacCode = json["SACCode"];
    }
    if (json["regionalNames"] is List) {
      regionalNames = List<String>.from(json["regionalNames"].map((x) => x.toString()));
    }
    if (json["categoryId"] is num) {
      categoryId = (json["categoryId"] as num).toInt();
    }
    if (json["manufacturerId"] is num) {
      manufacturerId = (json["manufacturerId"] as num).toInt();
    }
    if (json["itemClass"] is num) {
      itemClass = (json["itemClass"] as num).toInt();
    }
    if (json["purchaseRate"] is num) {
      purchaseRate = (json["purchaseRate"] as num).toDouble();
    }
    if (json["salesRate"] is num) {
      salesRate = (json["salesRate"] as num).toDouble();
    }
    if (json["mrp"] is num) {
      mrp = (json["mrp"] as num).toDouble();
    }
    if (json["stock"] is num) {
      stock = (json["stock"] as num).toDouble();
    }
    if (json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if (json["salesInclusive"] is bool) {
      salesInclusive = json["salesInclusive"];
    }
    if (json["purchaseInclusive"] is bool) {
      purchaseInclusive = json["purchaseInclusive"];
    }
    if (json["unit"] is String) {
      unit = json["unit"];
    }
    if (json["netWeight"] is num) {
      netWeight = (json["netWeight"] as num).toDouble();
    }
    if (json["rack"] is String) {
      rack = json["rack"];
    }
    if (json["image"] is String) {
      image = json["image"];
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["branchIds"] is List) {
      branchIds = List<int>.from(json["branchIds"].map((x) {
        if (x is num) {
          return x.toInt();
        }
        return 0;
      }));
    }
    if (json["variantType"] is num) {
      variantType = (json["variantType"] as num).toInt();
    }
    if (json["baseUnit"] is String) {
      baseUnit = json["baseUnit"];
    }
    if (json["hasVariants"] is bool) {
      hasVariants = json["hasVariants"];
    }
    if (json["variants"] is List) {
      variants = (json["variants"] as List)
          .map((x) => ItemVariant.fromJson(x))
          .toList();
    }
    if (json["serialNumberAvailable"] is bool) {
      serialNumberAvailable = json["serialNumberAvailable"];
    } else if (json["SerialNumberAvailable"] is bool) {
      serialNumberAvailable = json["SerialNumberAvailable"];
    }
    if (json["serialNumbers"] is List) {
      serialNumbers = List<String>.from(
        json["serialNumbers"].map((x) => x.toString()),
      );
    } else if (json["SerialNumbers"] is List) {
      serialNumbers = List<String>.from(
        json["SerialNumbers"].map((x) => x.toString()),
      );
    }
    if (json["alsoRental"] is bool) {
      alsoRental = json["alsoRental"];
    }
    if (json["rentalRate"] is num) {
      rentalRate = (json["rentalRate"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["itemCode"] = itemCode;
    _data["barcode"] = barcode;
    _data["itemName"] = itemName;
    _data["hsnCode"] = hsnCode;
    _data["sacCode"] = sacCode;
    _data["regionalNames"] = regionalNames;
    _data["categoryId"] = categoryId;
    _data["manufacturerId"] = manufacturerId;
    _data["itemClass"] = itemClass;
    _data["purchaseRate"] = purchaseRate;
    _data["salesRate"] = salesRate;
    _data["mrp"] = mrp;
    _data["stock"] = stock;
    _data["tax"] = tax;
    _data["salesInclusive"] = salesInclusive;
    _data["purchaseInclusive"] = purchaseInclusive;
    _data["unit"] = unit;
    _data["netWeight"] = netWeight;
    _data["rack"] = rack;
    _data["image"] = image;
    _data["isActive"] = isActive;
    _data["branchIds"] = branchIds;
    _data["variantType"] = variantType;
    _data["baseUnit"] = baseUnit;
    _data["hasVariants"] = hasVariants;
    _data["serialNumberAvailable"] = serialNumberAvailable;
    _data["serialNumbers"] = serialNumbers;
    _data["alsoRental"] = alsoRental;
    _data["rentalRate"] = rentalRate;
    if (hasVariants == true && variants != null) {
      _data["variants"] = variants!.map((v) => v.toJson()).toList();
    }
    return _data;
  }
}
