// Variant model for response
class ItemVariantResponse {
  int? id;
  int? itemId;
  String? name;
  num? multiplier;
  num? price;
  num? mrp;
  num? saleRate;
  num? purchaseRate;
  num? tax;
  num? calculatedPrice;
  num? stock;
  String? barcode;
  int? sortOrder;
  bool? isActive;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;
  num? rentalRate;

  ItemVariantResponse({
    this.id,
    this.itemId,
    this.name,
    this.multiplier,
    this.price,
    this.mrp,
    this.saleRate,
    this.purchaseRate,
    this.tax,
    this.calculatedPrice,
    this.stock,
    this.barcode,
    this.sortOrder,
    this.isActive,
    this.serialNumberAvailable,
    this.serialNumbers,
    this.rentalRate,
  });

  ItemVariantResponse.fromJson(Map<String, dynamic> json) {
    if (json["id"] is int) id = json["id"];
    if (json["itemId"] is int) itemId = json["itemId"];
    if (json["name"] is String) name = json["name"];
    if (json["multiplier"] is num) multiplier = json["multiplier"];
    if (json["price"] is num) price = json["price"];
    if (json["mrp"] is num) mrp = json["mrp"];
    if (json["saleRate"] is num) saleRate = json["saleRate"];
    if (json["purchaseRate"] is num) purchaseRate = json["purchaseRate"];
    if (json["tax"] is num) tax = json["tax"];
    if (json["calculatedPrice"] is num) calculatedPrice = json["calculatedPrice"];
    if (json["stock"] is num) stock = json["stock"];
    if (json["barcode"] is String) barcode = json["barcode"];
    if (json["sortOrder"] is int) sortOrder = json["sortOrder"];
    if (json["isActive"] is bool) isActive = json["isActive"];
    if (json["serialNumberAvailable"] is bool) serialNumberAvailable = json["serialNumberAvailable"];
    if (json["serialNumbers"] is List) {
      serialNumbers = List<String>.from(
        (json["serialNumbers"] as List).map((x) => x.toString()),
      );
    }
    if (json["rentalRate"] is num) rentalRate = json["rentalRate"];
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "itemId": itemId,
      "name": name,
      "multiplier": multiplier,
      "price": price,
      "mrp": mrp,
      "saleRate": saleRate,
      "purchaseRate": purchaseRate,
      "tax": tax,
      "calculatedPrice": calculatedPrice,
      "stock": stock,
      "barcode": barcode,
      "sortOrder": sortOrder,
      "isActive": isActive,
      "serialNumberAvailable": serialNumberAvailable,
      "serialNumbers": serialNumbers,
      "rentalRate": rentalRate,
    };
  }
}

class ItemsResponseModel {
  int? id;
  String? itemCode;
  String? barcode;
  String? itemName;
  int? categoryId;
  String? categoryName;
  int? itemClass;
  String? itemClassName;
  num? purchaseRate;
  num? salesRate;
  num? mrp;
  num? stock;
  num? tax;
  String? saleGstType;
  String? purchaseGstType;
  String? hsnCode;
  String? sacCode;
  String? regionalName;
  int? manufacturerId;
  String? manufacturerName;
  bool? salesInclusive;
  bool? purchaseInclusive;
  String? unit;
  num? netWeight;
  String? rack;
  num? cost;
  num? gstInPurchaseRate;
  num? gstInSalesRate;
  String? imageUrl;
  num? branchId;
  String? branchName;
  String? regionalLanguage;
  bool? switchToRegionalLanguage;
  bool? negativeStockEntry;
  bool? isActive;
  bool? serialNumberAvailable;
  List<String>? serialNumbers;
  // Variant fields
  int? variantType;
  String? variantTypeName;
  String? baseUnit;
  bool? hasVariants;
  List<ItemVariantResponse>? variants;
  // Rental fields
  bool? alsoRental;
  double? rentalRate;

  ItemsResponseModel({
    this.id,
    this.itemCode,
    this.barcode,
    this.itemName,
    this.categoryId,
    this.categoryName,
    this.itemClass,
    this.itemClassName,
    this.purchaseRate,
    this.salesRate,
    this.mrp,
    this.stock,
    this.tax,
    this.saleGstType,
    this.purchaseGstType,
    this.hsnCode,
    this.sacCode,
    this.regionalName,
    this.manufacturerId,
    this.manufacturerName,
    this.salesInclusive,
    this.purchaseInclusive,
    this.unit,
    this.netWeight,
    this.rack,
    this.cost,
    this.gstInPurchaseRate,
    this.gstInSalesRate,
    this.imageUrl,
    this.branchId,
    this.branchName,
    this.regionalLanguage,
    this.switchToRegionalLanguage,
    this.negativeStockEntry,
    this.isActive,
    this.serialNumberAvailable,
    this.serialNumbers,
    this.variantType,
    this.variantTypeName,
    this.baseUnit,
    this.hasVariants,
    this.variants,
    this.alsoRental,
    this.rentalRate,
  });

  ItemsResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is int) {
      id = json["id"];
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
    if (json["categoryId"] is int) {
      categoryId = json["categoryId"];
    }
    if (json["categoryName"] is String) {
      categoryName = json["categoryName"];
    }
    if (json["itemClass"] is int) {
      itemClass = json["itemClass"];
    }
    if (json["itemClassName"] is String) {
      itemClassName = json["itemClassName"];
    }
    if (json["purchaseRate"] is num) {
      purchaseRate = json["purchaseRate"];
    }
    if (json["salesRate"] is num) {
      salesRate = json["salesRate"];
    }
    if (json["mrp"] is num) {
      mrp = json["mrp"];
    }
    if (json["stock"] is num) {
      stock = json["stock"];
    }
    if (json["tax"] is num) {
      tax = json["tax"];
    }
    if (json["saleGstType"] is String) {
      saleGstType = json["saleGstType"];
    } else if (json["gstType"] is String) {
      saleGstType = json["gstType"];
    }
    if (json["purchaseGstType"] is String) {
      purchaseGstType = json["purchaseGstType"];
    } else if (json["gstType"] is String) {
      purchaseGstType = json["gstType"];
    }
    if (json["hsnCode"] is String) {
      hsnCode = json["hsnCode"];
    }
    if (json["sacCode"] is String) {
      sacCode = json["sacCode"];
    } else if (json["SACCode"] is String) {
      sacCode = json["SACCode"];
    }
    if (json["regionalName"] is String) {
      regionalName = json["regionalName"];
    }
    if (json["manufacturerId"] is int) {
      manufacturerId = json["manufacturerId"];
    }
    if (json["manufacturerName"] is String) {
      manufacturerName = json["manufacturerName"];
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
      netWeight = json["netWeight"];
    }
    if (json["rack"] is String) {
      rack = json["rack"];
    }
    if (json["cost"] is num) {
      cost = json["cost"];
    } else if (json["costValue"] is num) {
      cost = json["costValue"];
    }
    if (json["gstInPurchaseRate"] is num) {
      gstInPurchaseRate = json["gstInPurchaseRate"];
    }
    if (json["gstInSalesRate"] is num) {
      gstInSalesRate = json["gstInSalesRate"];
    }
    if (json["imageUrl"] is String) {
      imageUrl = json["imageUrl"];
    }
    if (json["branchId"] is num) {
      branchId = json["branchId"];
    }
    if (json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if (json["regionalLanguage"] is String) {
      regionalLanguage = json["regionalLanguage"];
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
        json["serialNumbers"].map((x) => x.toString()),
      );
    } else if (json["SerialNumbers"] is List) {
      serialNumbers = List<String>.from(
        json["SerialNumbers"].map((x) => x.toString()),
      );
    }
    if (json["variantType"] is int) {
      variantType = json["variantType"];
    }
    if (json["variantTypeName"] is String) {
      variantTypeName = json["variantTypeName"];
    }
    if (json["baseUnit"] is String) {
      baseUnit = json["baseUnit"];
    }
    if (json["hasVariants"] is bool) {
      hasVariants = json["hasVariants"];
    }
    if (json["variants"] is List) {
      variants = (json["variants"] as List)
          .map((v) => ItemVariantResponse.fromJson(v))
          .toList();
    }
    if (json["alsoRental"] is bool) {
      alsoRental = json["alsoRental"];
    }
    if (json["rentalRate"] is num) {
      rentalRate = (json["rentalRate"] as num).toDouble();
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
    data["itemClass"] = itemClass;
    data["itemClassName"] = itemClassName;
    data["purchaseRate"] = purchaseRate;
    data["salesRate"] = salesRate;
    data["mrp"] = mrp;
    data["stock"] = stock;
    data["tax"] = tax;
    data["saleGstType"] = saleGstType;
    data["purchaseGstType"] = purchaseGstType;
    data["hsnCode"] = hsnCode;
    data["sacCode"] = sacCode;
    data["regionalName"] = regionalName;
    data["manufacturerId"] = manufacturerId;
    data["manufacturerName"] = manufacturerName;
    data["salesInclusive"] = salesInclusive;
    data["purchaseInclusive"] = purchaseInclusive;
    data["unit"] = unit;
    data["netWeight"] = netWeight;
    data["rack"] = rack;
    data["cost"] = cost;
    data["gstInPurchaseRate"] = gstInPurchaseRate;
    data["gstInSalesRate"] = gstInSalesRate;
    data["imageUrl"] = imageUrl;
    data["branchId"] = branchId;
    data["branchName"] = branchName;
    data["regionalLanguage"] = regionalLanguage;
    data["switchToRegionalLanguage"] = switchToRegionalLanguage;
    data["negativeStockEntry"] = negativeStockEntry;
    data["isActive"] = isActive;
    data["serialNumberAvailable"] = serialNumberAvailable;
    data["serialNumbers"] = serialNumbers;
    data["variantType"] = variantType;
    data["variantTypeName"] = variantTypeName;
    data["baseUnit"] = baseUnit;
    data["hasVariants"] = hasVariants;
    data["variants"] = variants?.map((v) => v.toJson()).toList();
    data["alsoRental"] = alsoRental;
    data["rentalRate"] = rentalRate;
    return data;
  }
}
