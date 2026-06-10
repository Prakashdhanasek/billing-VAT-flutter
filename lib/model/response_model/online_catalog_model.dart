class OnlineCatalogItem {
  int? id;
  int? itemId;
  int? categoryId;
  String? categoryName;
  String? itemName;
  String? onlineName;
  String? shortDescription;
  String? description;
  double? onlinePrice;
  double? onlineMrp;
  String? unitLabel;
  int? displayOrder;
  bool? isAvailable;
  int? onlineAvailableQty;
  List<CatalogImage>? images;
  List<CatalogHighlight>? highlights;
  List<CatalogVariant>? variants;

  OnlineCatalogItem({
    this.id,
    this.itemId,
    this.categoryId,
    this.categoryName,
    this.itemName,
    this.onlineName,
    this.shortDescription,
    this.description,
    this.onlinePrice,
    this.onlineMrp,
    this.unitLabel,
    this.displayOrder,
    this.isAvailable,
    this.onlineAvailableQty,
    this.images,
    this.highlights,
    this.variants,
  });

  OnlineCatalogItem.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    itemId = json['itemId'] is int ? json['itemId'] : null;
    categoryId = json['categoryId'] is int ? json['categoryId'] : null;
    categoryName = json['categoryName'] is String ? json['categoryName'] : null;
    itemName = json['itemName'] is String ? json['itemName'] : null;
    onlineName = json['onlineName'] is String ? json['onlineName'] : null;
    shortDescription =
        json['shortDescription'] is String ? json['shortDescription'] : null;
    description = json['description'] is String ? json['description'] : null;
    onlinePrice = json['onlinePrice'] != null
        ? (json['onlinePrice'] as num).toDouble()
        : null;
    onlineMrp = json['onlineMrp'] != null
        ? (json['onlineMrp'] as num).toDouble()
        : null;
    unitLabel = json['unitLabel'] is String ? json['unitLabel'] : null;
    displayOrder = json['displayOrder'] is int ? json['displayOrder'] : null;
    isAvailable = json['isAvailable'] is bool ? json['isAvailable'] : null;
    onlineAvailableQty = json['onlineAvailableQty'] is int ? json['onlineAvailableQty'] : null;
    if (json['images'] is List) {
      images = (json['images'] as List)
          .map((e) => CatalogImage.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['highlights'] is List) {
      highlights = (json['highlights'] as List)
          .map((e) => CatalogHighlight.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['variants'] is List) {
      variants = (json['variants'] as List)
          .map((e) => CatalogVariant.fromJson(e as Map<String, dynamic>))
          .toList();
    }
  }
}

class CatalogImage {
  int? id;
  String? imageUrl;
  int? displayOrder;

  CatalogImage({this.id, this.imageUrl, this.displayOrder});

  CatalogImage.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    imageUrl = json['imageUrl'] is String ? json['imageUrl'] : null;
    displayOrder = json['displayOrder'] is int ? json['displayOrder'] : null;
  }
}

class CatalogHighlight {
  int? id;
  String? key;
  String? value;
  int? displayOrder;

  CatalogHighlight({this.id, this.key, this.value, this.displayOrder});

  CatalogHighlight.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    key = json['key'] is String ? json['key'] : null;
    value = json['value'] is String ? json['value'] : null;
    displayOrder = json['displayOrder'] is int ? json['displayOrder'] : null;
  }
}

class CatalogVariant {
  int? id;
  int? itemVariantId;
  String? variantName;
  double? onlinePrice;
  double? onlineMrp;
  String? unitLabel;
  bool? isAvailable;
  int? displayOrder;

  CatalogVariant({
    this.id,
    this.itemVariantId,
    this.variantName,
    this.onlinePrice,
    this.onlineMrp,
    this.unitLabel,
    this.isAvailable,
    this.displayOrder,
  });

  CatalogVariant.fromJson(Map<String, dynamic> json) {
    id = json['id'] is int ? json['id'] : null;
    itemVariantId = json['itemVariantId'] is int ? json['itemVariantId'] : null;
    variantName = json['variantName'] is String ? json['variantName'] : null;
    onlinePrice = json['onlinePrice'] != null
        ? (json['onlinePrice'] as num).toDouble()
        : null;
    onlineMrp = json['onlineMrp'] != null
        ? (json['onlineMrp'] as num).toDouble()
        : null;
    unitLabel = json['unitLabel'] is String ? json['unitLabel'] : null;
    isAvailable = json['isAvailable'] is bool ? json['isAvailable'] : null;
    displayOrder = json['displayOrder'] is int ? json['displayOrder'] : null;
  }
}
