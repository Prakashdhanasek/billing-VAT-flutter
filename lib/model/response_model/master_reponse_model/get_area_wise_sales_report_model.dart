class GetAreaWiseSalesReportModel {
  final List<AreaWiseData>? areas;
  final double? grandTotalQty;
  final double? grandTotalAmount;

  GetAreaWiseSalesReportModel({
    this.areas,
    this.grandTotalQty,
    this.grandTotalAmount,
  });

  factory GetAreaWiseSalesReportModel.fromJson(Map<String, dynamic> json) {
    return GetAreaWiseSalesReportModel(
      areas: json['areas'] != null
          ? (json['areas'] as List)
              .map((e) => AreaWiseData.fromJson(e))
              .toList()
          : null,
      grandTotalQty: (json['grandTotalQty'] as num?)?.toDouble(),
      grandTotalAmount: (json['grandTotalAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'areas': areas?.map((e) => e.toJson()).toList(),
      'grandTotalQty': grandTotalQty,
      'grandTotalAmount': grandTotalAmount,
    };
  }
}

class AreaWiseData {
  final String? areaName;
  final List<AreaWiseCustomer>? customers;
  final double? totalQty;
  final double? totalAmount;

  AreaWiseData({
    this.areaName,
    this.customers,
    this.totalQty,
    this.totalAmount,
  });

  factory AreaWiseData.fromJson(Map<String, dynamic> json) {
    return AreaWiseData(
      areaName: json['areaName'] as String?,
      customers: json['customers'] != null
          ? (json['customers'] as List)
              .map((e) => AreaWiseCustomer.fromJson(e))
              .toList()
          : null,
      totalQty: (json['totalQty'] as num?)?.toDouble(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'areaName': areaName,
      'customers': customers?.map((e) => e.toJson()).toList(),
      'totalQty': totalQty,
      'totalAmount': totalAmount,
    };
  }
}

class AreaWiseCustomer {
  final int? customerId;
  final String? customerName;
  final String? mobileNumber;
  final List<AreaWiseItem>? items;
  final double? totalQty;
  final double? totalAmount;

  AreaWiseCustomer({
    this.customerId,
    this.customerName,
    this.mobileNumber,
    this.items,
    this.totalQty,
    this.totalAmount,
  });

  factory AreaWiseCustomer.fromJson(Map<String, dynamic> json) {
    return AreaWiseCustomer(
      customerId: (json['customerId'] as num?)?.toInt(),
      customerName: json['customerName'] as String?,
      mobileNumber: json['mobileNumber'] as String?,
      items: json['items'] != null
          ? (json['items'] as List)
              .map((e) => AreaWiseItem.fromJson(e))
              .toList()
          : null,
      totalQty: (json['totalQty'] as num?)?.toDouble(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'mobileNumber': mobileNumber,
      'items': items?.map((e) => e.toJson()).toList(),
      'totalQty': totalQty,
      'totalAmount': totalAmount,
    };
  }
}

class AreaWiseItem {
  final int? itemId;
  final String? itemName;
  final String? hsnCode;
  final int? variantId;
  final String? variantName;
  final double? qty;
  final double? amount;

  AreaWiseItem({
    this.itemId,
    this.itemName,
    this.hsnCode,
    this.variantId,
    this.variantName,
    this.qty,
    this.amount,
  });

  factory AreaWiseItem.fromJson(Map<String, dynamic> json) {
    return AreaWiseItem(
      itemId: (json['itemId'] as num?)?.toInt(),
      itemName: json['itemName'] as String?,
      hsnCode: json['hsnCode'] as String?,
      variantId: (json['variantId'] as num?)?.toInt(),
      variantName: json['variantName'] as String?,
      qty: (json['qty'] as num?)?.toDouble(),
      amount: (json['amount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'hsnCode': hsnCode,
      'variantId': variantId,
      'variantName': variantName,
      'qty': qty,
      'amount': amount,
    };
  }
}
