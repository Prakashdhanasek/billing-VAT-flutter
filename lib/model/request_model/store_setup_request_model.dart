import 'dart:convert';

StoreSetupRequestModel storeSetupRequestModelFromJson(String str) =>
    StoreSetupRequestModel.fromJson(json.decode(str));

String storeSetupRequestModelToJson(StoreSetupRequestModel data) =>
    json.encode(data.toJson());

class StoreSetupRequestModel {
  final String adminId;
  final String storeName;
  final String businessType;
  final String phone;
  final String email;
  final String address;
  final String city;
  final String? gstin;
  final List<BranchRequestModel> branches;

  StoreSetupRequestModel({
    required this.adminId,
    required this.storeName,
    required this.businessType,
    required this.phone,
    required this.email,
    required this.address,
    required this.city,
    this.gstin,
    required this.branches,
  });

  factory StoreSetupRequestModel.fromJson(Map<String, dynamic> json) =>
      StoreSetupRequestModel(
        adminId: json["adminId"] ?? "",
        storeName: json["storeName"] ?? "",
        businessType: json["businessType"] ?? "",
        phone: json["phone"] ?? "",
        email: json["email"] ?? "",
        address: json["address"] ?? "",
        city: json["city"] ?? "",
        gstin: json["gstin"],
        branches: json["branches"] != null
            ? List<BranchRequestModel>.from(
                json["branches"].map((x) => BranchRequestModel.fromJson(x)))
            : [],
      );

  Map<String, dynamic> toJson() => {
        "adminId": adminId,
        "storeName": storeName,
        "businessType": businessType,
        "phone": phone,
        "email": email,
        "address": address,
        "city": city,
        if (gstin != null && gstin!.isNotEmpty) "gstin": gstin,
        "branches": List<dynamic>.from(branches.map((x) => x.toJson())),
      };
}

class BranchRequestModel {
  final String branchName;
  final String branchType;
  final String status;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String? regionalLanguage;
  final String? invoicePrefix;
  final int? invoiceLastNumber;

  BranchRequestModel({
    required this.branchName,
    required this.branchType,
    required this.status,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    this.regionalLanguage,
    this.invoicePrefix,
    this.invoiceLastNumber,
  });

  factory BranchRequestModel.fromJson(Map<String, dynamic> json) =>
      BranchRequestModel(
        branchName: json["branchName"] ?? "",
        branchType: json["branchType"] ?? "",
        status: json["status"] ?? "",
        address: json["address"] ?? "",
        city: json["city"] ?? "",
        state: json["state"] ?? "",
        pincode: json["pincode"] ?? "",
        regionalLanguage: json["regionalLanguage"],
        invoicePrefix: json["invoicePrefix"],
        invoiceLastNumber: json["invoiceLastNumber"],
      );

  Map<String, dynamic> toJson() => {
        "branchName": branchName,
        "branchType": branchType,
        "status": status,
        "address": address,
        "city": city,
        "state": state,
        "pincode": pincode,
        if (regionalLanguage != null && regionalLanguage!.isNotEmpty)
          "regionalLanguage": regionalLanguage,
        if (invoicePrefix != null && invoicePrefix!.isNotEmpty)
          "invoicePrefix": invoicePrefix,
        if (invoiceLastNumber != null) "invoiceLastNumber": invoiceLastNumber,
      };
}
