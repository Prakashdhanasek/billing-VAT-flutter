class PriceListNameModel {
  final int id;
  final String priceListName;

  PriceListNameModel({
    required this.id,
    required this.priceListName,
  });

  factory PriceListNameModel.fromJson(Map<String, dynamic> json) {
    return PriceListNameModel(
      id: (json['id'] as num).toInt(),
      priceListName: json['priceListName'] as String? ?? '',
    );
  }

  static List<PriceListNameModel> fromJsonList(List<dynamic> jsonList) {
    return jsonList
        .map((e) => PriceListNameModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
