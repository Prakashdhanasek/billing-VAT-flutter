class CategoriesItemsResponseModel {
  int? id;
  String? categoryCode;
  String? categoryName;
  List<Items>? items;

  CategoriesItemsResponseModel({
    this.id,
    this.categoryCode,
    this.categoryName,
    this.items,
  });

  CategoriesItemsResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["categoryCode"] is String) {
      categoryCode = json["categoryCode"];
    }
    if (json["categoryName"] is String) {
      categoryName = json["categoryName"];
    }
    if (json["items"] is List) {
      items = json["items"] == null
          ? null
          : (json["items"] as List).map((e) => Items.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["categoryCode"] = categoryCode;
    data["categoryName"] = categoryName;
    if (items != null) {
      data["items"] = items?.map((e) => e.toJson()).toList();
    }
    return data;
  }

  static List<CategoriesItemsResponseModel> fromJsonList(
    List<dynamic> jsonList,
  ) {
    return jsonList
        .map((json) => CategoriesItemsResponseModel.fromJson(json))
        .toList();
  }
}

/// Variant model for items with variants
class ItemVariant {
  int? id;
  int? itemId;
  String? name;
  double? multiplier;
  double? price;
  double? calculatedPrice;
  double? mrp;
  double? saleRate;
  double? purchaseRate;
  double? tax;
  double? stock;
  String? barcode;
  double? gstInSalesRate;
  double? gstInPurchaseRate;
  int? sortOrder;
  bool? isActive;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;
  double? rentalRate;
  double? gstInRentalRate;

  ItemVariant({
    this.id,
    this.itemId,
    this.name,
    this.multiplier,
    this.price,
    this.calculatedPrice,
    this.mrp,
    this.saleRate,
    this.purchaseRate,
    this.tax,
    this.stock,
    this.barcode,
    this.gstInSalesRate,
    this.gstInPurchaseRate,
    this.sortOrder,
    this.isActive,
    this.serialNumberAvailable,
    this.serialNumbers,
    this.rentalRate,
    this.gstInRentalRate,
  });

  ItemVariant.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["itemId"] is num) {
      itemId = (json["itemId"] as num).toInt();
    }
    if (json["name"] is String) {
      name = json["name"];
    }
    if (json["multiplier"] is num) {
      multiplier = (json["multiplier"] as num).toDouble();
    }
    if (json["price"] is num) {
      price = (json["price"] as num).toDouble();
    }
    if (json["calculatedPrice"] is num) {
      calculatedPrice = (json["calculatedPrice"] as num).toDouble();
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
    if (json["gstInSalesRate"] is num) {
      gstInSalesRate = (json["gstInSalesRate"] as num).toDouble();
    }
    if (json["gstInPurchaseRate"] is num) {
      gstInPurchaseRate = (json["gstInPurchaseRate"] as num).toDouble();
    }
    if (json["sortOrder"] is num) {
      sortOrder = (json["sortOrder"] as num).toInt();
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["serialNumberAvailable"] is bool) {
      serialNumberAvailable = json["serialNumberAvailable"];
    }
    if (json["serialNumbers"] is List) {
      serialNumbers = List<String>.from(
        (json["serialNumbers"] as List).map((x) => x.toString()),
      );
    }
    if (json["rentalRate"] is num) {
      rentalRate = (json["rentalRate"] as num).toDouble();
    }
    if (json["gstInRentalRate"] is num) {
      gstInRentalRate = (json["gstInRentalRate"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["itemId"] = itemId;
    data["name"] = name;
    data["multiplier"] = multiplier;
    data["price"] = price;
    data["calculatedPrice"] = calculatedPrice;
    data["mrp"] = mrp;
    data["saleRate"] = saleRate;
    data["purchaseRate"] = purchaseRate;
    data["tax"] = tax;
    data["stock"] = stock;
    data["barcode"] = barcode;
    data["gstInSalesRate"] = gstInSalesRate;
    data["gstInPurchaseRate"] = gstInPurchaseRate;
    data["sortOrder"] = sortOrder;
    data["isActive"] = isActive;
    data["serialNumberAvailable"] = serialNumberAvailable;
    data["serialNumbers"] = serialNumbers;
    data["rentalRate"] = rentalRate;
    data["gstInRentalRate"] = gstInRentalRate;
    return data;
  }
}

class Items {
  int? id;
  String? itemCode;
  String? barcode;
  String? itemName;
  int? categoryId;
  String? categoryName;
  String? regionalName;
  int? itemClass;
  double? stock;
  double? salesRate;
  double? purchaseRate;
  double? mrp;
  double? tax;
  String? imageUrl;
  int? branchId;
  String? gstType;
  double? gstInPurchaseRate;
  double? gstInSalesRate;
  bool? salesInclusive;
  bool? purchaseInclusive;
  double? costValue;
  double? saleValue;
  bool? switchToRegionalLanguage;
  bool? negativeStockEntry;
  bool? isActive;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;
  int? variantType; // 0 = no variants, 1 = weight-based, 2 = size-based
  String? baseUnit;
  bool? hasVariants;
  List<ItemVariant>? variants;
  bool? alsoRental;
  double? rentalRate;
  double? gstInRentalRate;

  Items({
    this.id,
    this.itemCode,
    this.barcode,
    this.itemName,
    this.categoryId,
    this.categoryName,
    this.regionalName,
    this.itemClass,
    this.stock,
    this.salesRate,
    this.purchaseRate,
    this.mrp,
    this.tax,
    this.imageUrl,
    this.branchId,
    this.gstType,
    this.gstInPurchaseRate,
    this.gstInSalesRate,
    this.salesInclusive,
    this.purchaseInclusive,
    this.costValue,
    this.saleValue,
    this.switchToRegionalLanguage,
    this.negativeStockEntry,
    this.isActive,
    this.serialNumberAvailable,
    this.serialNumbers,
    this.variantType,
    this.baseUnit,
    this.hasVariants,
    this.variants,
    this.alsoRental,
    this.rentalRate,
    this.gstInRentalRate,
  });

  Items.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["itemCode"] is String) {
      itemCode = json["itemCode"];
    }
    if (json["barcode"] is String) {
      barcode = json["barcode"];
    }
    if (json["itemName"] is String) {
      itemName = json["itemName"];
    }
    if (json["categoryId"] is num) {
      categoryId = (json["categoryId"] as num).toInt();
    }
    if (json["categoryName"] is String) {
      categoryName = json["categoryName"];
    }
    if (json["regionalName"] is String) {
      regionalName = json["regionalName"];
    }
    if (json["itemClass"] is num) {
      itemClass = (json["itemClass"] as num).toInt();
    }
    if (json["stock"] is num) {
      stock = (json["stock"] as num).toDouble();
    }
    if (json["salesRate"] is num) {
      salesRate = (json["salesRate"] as num).toDouble();
    }
    if (json["purchaseRate"] is num) {
      purchaseRate = (json["purchaseRate"] as num).toDouble();
    }
    if (json["mrp"] is num) {
      mrp = (json["mrp"] as num).toDouble();
    }
    if (json["tax"] is num) {
      tax = (json["tax"] as num).toDouble();
    }
    if (json["imageUrl"] is String) {
      imageUrl = json["imageUrl"];
    }
    if (json["branchId"] is num) {
      branchId = (json["branchId"] as num).toInt();
    }
    if (json["gstType"] is String) {
      gstType = json["gstType"];
    }
    if (json["gstInPurchaseRate"] is num) {
      gstInPurchaseRate = (json["gstInPurchaseRate"] as num).toDouble();
    }
    if (json["gstInSalesRate"] is num) {
      gstInSalesRate = (json["gstInSalesRate"] as num).toDouble();
    }
    if (json["salesInclusive"] is bool) {
      salesInclusive = json["salesInclusive"];
    }
    if (json["purchaseInclusive"] is bool) {
      purchaseInclusive = json["purchaseInclusive"];
    }
    if (json["costValue"] is num) {
      costValue = (json["costValue"] as num).toDouble();
    }
    if (json["saleValue"] is num) {
      saleValue = (json["saleValue"] as num).toDouble();
    }
    if (json["switchToRegionalLanguage"] is bool) {
      switchToRegionalLanguage = json["switchToRegionalLanguage"];
    }
    if (json["negativeStockEntry"] is bool) {
      negativeStockEntry = json["negativeStockEntry"];
    }
    if (json["isActive"] is bool) {
      isActive = json["isActive"];
    }
    if (json["serialNumberAvailable"] is bool) {
      serialNumberAvailable = json["serialNumberAvailable"];
    } else if (json["SerialNumberAvailable"] is bool) {
      serialNumberAvailable = json["SerialNumberAvailable"];
    }
    if (json["serialNumbers"] is List) {
      serialNumbers = List<String>.from(
        (json["serialNumbers"] as List).map((x) => x.toString()),
      );
    } else if (json["SerialNumbers"] is List) {
      serialNumbers = List<String>.from(
        (json["SerialNumbers"] as List).map((x) => x.toString()),
      );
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
      variants = (json["variants"] as List?)
          ?.map((e) => ItemVariant.fromJson(e))
          .toList();
    }
    if (json["alsoRental"] is bool) {
      alsoRental = json["alsoRental"];
    }
    if (json["rentalRate"] is num) {
      rentalRate = (json["rentalRate"] as num).toDouble();
    }
    if (json["gstInRentalRate"] is num) {
      gstInRentalRate = (json["gstInRentalRate"] as num).toDouble();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["itemCode"] = itemCode;
    data["barcode"] = barcode;
    data["itemName"] = itemName;
    data["categoryId"] = categoryId;
    data["categoryName"] = categoryName;
    data["regionalName"] = regionalName;
    data["itemClass"] = itemClass;
    data["stock"] = stock;
    data["salesRate"] = salesRate;
    data["purchaseRate"] = purchaseRate;
    data["mrp"] = mrp;
    data["tax"] = tax;
    data["imageUrl"] = imageUrl;
    data["branchId"] = branchId;
    data["gstType"] = gstType;
    data["gstInPurchaseRate"] = gstInPurchaseRate;
    data["gstInSalesRate"] = gstInSalesRate;
    data["salesInclusive"] = salesInclusive;
    data["purchaseInclusive"] = purchaseInclusive;
    data["costValue"] = costValue;
    data["saleValue"] = saleValue;
    data["switchToRegionalLanguage"] = switchToRegionalLanguage;
    data["negativeStockEntry"] = negativeStockEntry;
    data["isActive"] = isActive;
    data["serialNumberAvailable"] = serialNumberAvailable;
    data["serialNumbers"] = serialNumbers;
    data["variantType"] = variantType;
    data["baseUnit"] = baseUnit;
    data["hasVariants"] = hasVariants;
    if (variants != null) {
      data["variants"] = variants?.map((e) => e.toJson()).toList();
    }
    data["alsoRental"] = alsoRental;
    data["rentalRate"] = rentalRate;
    data["gstInRentalRate"] = gstInRentalRate;
    return data;
  }
}
