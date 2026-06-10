class InvoiceListResponseModel {
  int? id;
  int? customerId;
  String? customerName;
  String? invoiceNumber;
  String? date;
  double? totalAmount;

  InvoiceListResponseModel({
    this.id,
    this.customerId,
    this.customerName,
    this.invoiceNumber,
    this.date,
    this.totalAmount,
  });

  InvoiceListResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is int) id = json["id"];
    if (json["customerId"] is int) customerId = json["customerId"];
    if (json["customerName"] is String) customerName = json["customerName"];
    if (json["invoiceNumber"] is String) invoiceNumber = json["invoiceNumber"];
    if (json["date"] is String) date = json["date"];
    if (json["totalAmount"] is num) totalAmount = (json["totalAmount"] as num).toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["customerId"] = customerId;
    data["customerName"] = customerName;
    data["invoiceNumber"] = invoiceNumber;
    data["date"] = date;
    data["totalAmount"] = totalAmount;
    return data;
  }
}
