import 'dart:convert';

PlanResponse planResponseFromJson(String str) =>
    PlanResponse.fromJson(json.decode(str));

List<Plan> planFromJson(String str) =>
    List<Plan>.from(json.decode(str).map((x) => Plan.fromJson(x)));

String planToJson(List<Plan> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class PlanResponse {
  List<Plan> plans;
  String? supportPhone;
  String? supportEmail;

  PlanResponse({
    required this.plans,
    this.supportPhone,
    this.supportEmail,
  });

  factory PlanResponse.fromJson(Map<String, dynamic> json) => PlanResponse(
        plans: json["plans"] == null
            ? []
            : List<Plan>.from(json["plans"].map((x) => Plan.fromJson(x))),
        supportPhone: json["supportPhone"],
        supportEmail: json["supportEmail"],
      );
}

class Plan {
  int? id;
  String? planName;
  String? description;
  double? saleRate;
  double? discountRate;
  int? durationInDays;
  String? productType;
  String? planType;
  List<String>? images;
  String? createdDate;
  String? updatedDate;
  bool? isActive;
  String? createdBy;
  String? updatedBy;
  int? distributorId;
  String? planId;

  Plan({
    this.id,
    this.planName,
    this.description,
    this.saleRate,
    this.discountRate,
    this.durationInDays,
    this.productType,
    this.planType,
    this.images,
    this.createdDate,
    this.updatedDate,
    this.isActive,
    this.createdBy,
    this.updatedBy,
    this.distributorId,
    this.planId,
  });

  factory Plan.fromJson(Map<String, dynamic> json) => Plan(
        id: json["id"],
        planName: json["planName"],
        description: json["description"],
        saleRate: json["saleRate"]?.toDouble(),
        discountRate: json["discountRate"]?.toDouble(),
        durationInDays: json["durationInDays"],
        productType: json["productType"],
        planType: json["planType"],
        images: json["images"] == null
            ? []
            : List<String>.from(json["images"].map((x) => x)),
        createdDate: json["createdDate"],
        updatedDate: json["updatedDate"],
        isActive: json["isActive"],
        createdBy: json["createdBy"],
        updatedBy: json["updatedBy"],
        distributorId: json["distributorId"],
        planId: json["planId"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "planName": planName,
        "description": description,
        "saleRate": saleRate,
        "discountRate": discountRate,
        "durationInDays": durationInDays,
        "productType": productType,
        "planType": planType,
        "images":
            images == null ? [] : List<dynamic>.from(images!.map((x) => x)),
        "createdDate": createdDate,
        "updatedDate": updatedDate,
        "isActive": isActive,
        "createdBy": createdBy,
        "updatedBy": updatedBy,
        "distributorId": distributorId,
        "planId": planId,
      };
}
