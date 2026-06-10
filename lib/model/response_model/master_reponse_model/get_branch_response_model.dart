
class GetBranchResponseModel {
  int? id;
  int? storeId;
  String? adminId;
  String? branchName;
  String? branchCode;
  String? branchType;
  String? status;
  String? address;
  String? city;
  String? state;
  String? pincode;
  String? regionalLanguage;
  String? invoicePrefix;
  int? invoiceLastNumber;
  String? localSalesInvoicePrefix;
  int? localSalesInvoiceLastNumber;
  int? tableCount;
  String? createdAt;
  String? updatedAt;

  GetBranchResponseModel({this.id, this.storeId, this.adminId, this.branchName, this.branchCode, this.branchType, this.status, this.address, this.city, this.state, this.pincode, this.regionalLanguage, this.invoicePrefix, this.invoiceLastNumber, this.localSalesInvoicePrefix, this.localSalesInvoiceLastNumber, this.tableCount, this.createdAt, this.updatedAt});

  GetBranchResponseModel.fromJson(Map<String, dynamic> json) {
    if(json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if(json["storeId"] is num) {
      storeId = (json["storeId"] as num).toInt();
    }
    if(json["adminId"] is String) {
      adminId = json["adminId"];
    }
    if(json["branchName"] is String) {
      branchName = json["branchName"];
    }
    if(json["branchCode"] is String) {
      branchCode = json["branchCode"];
    }
    if(json["branchType"] is String) {
      branchType = json["branchType"];
    }
    if(json["status"] is String) {
      status = json["status"];
    }
    if(json["address"] is String) {
      address = json["address"];
    }
    if(json["city"] is String) {
      city = json["city"];
    }
    if(json["state"] is String) {
      state = json["state"];
    }
    if(json["pincode"] is String) {
      pincode = json["pincode"];
    }
    if(json["regionalLanguage"] is String) {
      regionalLanguage = json["regionalLanguage"];
    }
    if(json["tableCount"] is num) {
      tableCount = (json["tableCount"] as num).toInt();
    }
    if(json["invoicePrefix"] is String) {
      invoicePrefix = json["invoicePrefix"];
    }
    if(json["invoiceLastNumber"] is num) {
      invoiceLastNumber = (json["invoiceLastNumber"] as num).toInt();
    }
    if(json["localSalesInvoicePrefix"] is String) {
      localSalesInvoicePrefix = json["localSalesInvoicePrefix"];
    }
    if(json["localSalesInvoiceLastNumber"] is num) {
      localSalesInvoiceLastNumber = (json["localSalesInvoiceLastNumber"] as num).toInt();
    }
    if(json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
    if(json["updatedAt"] is String) {
      updatedAt = json["updatedAt"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> _data = <String, dynamic>{};
    _data["id"] = id;
    _data["storeId"] = storeId;
    _data["adminId"] = adminId;
    _data["branchName"] = branchName;
    _data["branchCode"] = branchCode;
    _data["branchType"] = branchType;
    _data["status"] = status;
    _data["address"] = address;
    _data["city"] = city;
    _data["state"] = state;
    _data["pincode"] = pincode;
    _data["regionalLanguage"] = regionalLanguage;
    _data["tableCount"] = tableCount;
    _data["invoicePrefix"] = invoicePrefix;
    _data["invoiceLastNumber"] = invoiceLastNumber;
    _data["localSalesInvoicePrefix"] = localSalesInvoicePrefix;
    _data["localSalesInvoiceLastNumber"] = localSalesInvoiceLastNumber;
    _data["createdAt"] = createdAt;
    _data["updatedAt"] = updatedAt;
    return _data;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GetBranchResponseModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}