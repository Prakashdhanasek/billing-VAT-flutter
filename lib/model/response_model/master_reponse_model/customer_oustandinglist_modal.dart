class CustomerOutstandingListModel {
  num? totalCreditAmount;
  num? totalOutstandingAmount;
  List<OutstandingCustomer>? customers;

  CustomerOutstandingListModel({
    this.totalCreditAmount,
    this.totalOutstandingAmount,
    this.customers,
  });

  CustomerOutstandingListModel.fromJson(Map<String, dynamic> json) {
    if (json["totalCreditAmount"] is num) {
      totalCreditAmount = json["totalCreditAmount"];
    }
    if (json["totalOutstandingAmount"] is num) {
      totalOutstandingAmount = json["totalOutstandingAmount"];
    }
    if (json["customers"] is List) {
      customers = (json["customers"] as List)
          .map((item) => OutstandingCustomer.fromJson(item))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["totalCreditAmount"] = totalCreditAmount;
    data["totalOutstandingAmount"] = totalOutstandingAmount;
    if (customers != null) {
      data["customers"] = customers!.map((item) => item.toJson()).toList();
    }
    return data;
  }
}

class OutstandingCustomer {
  int? id;
  int? customerId;
  String? customerName;
  String? customerCode;
  num? totalCreditAmount;
  num? totalOutstandingAmount;

  OutstandingCustomer({
    this.id,
    this.customerId,
    this.customerName,
    this.customerCode,
    this.totalCreditAmount,
    this.totalOutstandingAmount,
  });

  OutstandingCustomer.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["customerId"] is num) {
      customerId = (json["customerId"] as num).toInt();
    }
    if (json["customerName"] is String) {
      customerName = json["customerName"];
    }
    if (json["customerCode"] is String) {
      customerCode = json["customerCode"];
    }
    if (json["totalCreditAmount"] is num) {
      totalCreditAmount = json["totalCreditAmount"];
    }
    if (json["totalOutstandingAmount"] is num) {
      totalOutstandingAmount = json["totalOutstandingAmount"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["customerId"] = customerId;
    data["customerName"] = customerName;
    data["customerCode"] = customerCode;
    data["totalCreditAmount"] = totalCreditAmount;
    data["totalOutstandingAmount"] = totalOutstandingAmount;
    return data;
  }
}
