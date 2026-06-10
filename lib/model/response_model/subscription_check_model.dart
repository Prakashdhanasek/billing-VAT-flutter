import 'dart:convert';

SubscriptionCheck subscriptionCheckFromJson(String str) =>
    SubscriptionCheck.fromJson(json.decode(str));

String subscriptionCheckToJson(SubscriptionCheck data) =>
    json.encode(data.toJson());

class SubscriptionCheck {
  bool? hasActiveSubscription;
  ActiveSubscription? activeSubscription;
  ActiveSubscription? queuedSubscription;
  bool? isExpiringSoon;
  int? daysUntilExpiry;
  List<BranchSubscription>? branchSubscriptions;

  SubscriptionCheck({
    this.hasActiveSubscription,
    this.activeSubscription,
    this.queuedSubscription,
    this.isExpiringSoon,
    this.daysUntilExpiry,
    this.branchSubscriptions,
  });

  factory SubscriptionCheck.fromJson(Map<String, dynamic> json) =>
      SubscriptionCheck(
        hasActiveSubscription: json["hasActiveSubscription"],
        activeSubscription: json["activeSubscription"] != null
            ? ActiveSubscription.fromJson(json["activeSubscription"])
            : null,
        queuedSubscription: json["queuedSubscription"] != null
            ? ActiveSubscription.fromJson(json["queuedSubscription"])
            : null,
        isExpiringSoon: json["isExpiringSoon"],
        daysUntilExpiry: json["daysUntilExpiry"],
        branchSubscriptions: json["branchSubscriptions"] != null
            ? (json["branchSubscriptions"] as List)
                .map((e) => BranchSubscription.fromJson(e))
                .toList()
            : null,
      );

  Map<String, dynamic> toJson() => {
        "hasActiveSubscription": hasActiveSubscription,
        "activeSubscription": activeSubscription?.toJson(),
        "queuedSubscription": queuedSubscription?.toJson(),
        "isExpiringSoon": isExpiringSoon,
        "daysUntilExpiry": daysUntilExpiry,
        "branchSubscriptions":
            branchSubscriptions?.map((e) => e.toJson()).toList(),
      };
}

class BranchSubscription {
  int? branchId;
  String? branchName;
  bool? hasActiveSubscription;
  ActiveSubscription? activeSubscription;
  ActiveSubscription? queuedSubscription;
  bool? isExpiringSoon;
  int? daysUntilExpiry;

  BranchSubscription({
    this.branchId,
    this.branchName,
    this.hasActiveSubscription,
    this.activeSubscription,
    this.queuedSubscription,
    this.isExpiringSoon,
    this.daysUntilExpiry,
  });

  factory BranchSubscription.fromJson(Map<String, dynamic> json) =>
      BranchSubscription(
        branchId: json["branchId"],
        branchName: json["branchName"],
        hasActiveSubscription: json["hasActiveSubscription"],
        activeSubscription: json["activeSubscription"] != null
            ? ActiveSubscription.fromJson(json["activeSubscription"])
            : null,
        queuedSubscription: json["queuedSubscription"] != null
            ? ActiveSubscription.fromJson(json["queuedSubscription"])
            : null,
        isExpiringSoon: json["isExpiringSoon"],
        daysUntilExpiry: json["daysUntilExpiry"],
      );

  Map<String, dynamic> toJson() => {
        "branchId": branchId,
        "branchName": branchName,
        "hasActiveSubscription": hasActiveSubscription,
        "activeSubscription": activeSubscription?.toJson(),
        "queuedSubscription": queuedSubscription?.toJson(),
        "isExpiringSoon": isExpiringSoon,
        "daysUntilExpiry": daysUntilExpiry,
      };
}

class ActiveSubscription {
  int? id;
  String? userId;
  String? userName;
  int? storeId;
  int? branchId;
  String? branchName;
  int? planId;
  String? planName;
  String? planType;
  String? razorpayOrderId;
  String? status;
  String? startDate;
  String? endDate;
  int? remainingDays;
  String? createdAt;
  String? activatedAt;
  String? expiredAt;
  double? amount;
  String? deviceId;

  ActiveSubscription({
    this.id,
    this.userId,
    this.userName,
    this.storeId,
    this.branchId,
    this.branchName,
    this.planId,
    this.planName,
    this.planType,
    this.razorpayOrderId,
    this.status,
    this.startDate,
    this.endDate,
    this.remainingDays,
    this.createdAt,
    this.activatedAt,
    this.expiredAt,
    this.amount,
    this.deviceId,
  });

  factory ActiveSubscription.fromJson(Map<String, dynamic> json) =>
      ActiveSubscription(
        id: json["id"],
        userId: json["userId"],
        userName: json["userName"],
        storeId: json["storeId"],
        branchId: json["branchId"],
        branchName: json["branchName"],
        planId: json["planId"],
        planName: json["planName"],
        planType: json["planType"],
        razorpayOrderId: json["razorpayOrderId"],
        status: json["status"],
        startDate: json["startDate"],
        endDate: json["endDate"],
        remainingDays: json["remainingDays"],
        createdAt: json["createdAt"],
        activatedAt: json["activatedAt"],
        expiredAt: json["expiredAt"],
        amount: json["amount"]?.toDouble(),
        deviceId: json["deviceId"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "userId": userId,
        "userName": userName,
        "storeId": storeId,
        "branchId": branchId,
        "branchName": branchName,
        "planId": planId,
        "planName": planName,
        "planType": planType,
        "razorpayOrderId": razorpayOrderId,
        "status": status,
        "startDate": startDate,
        "endDate": endDate,
        "remainingDays": remainingDays,
        "createdAt": createdAt,
        "activatedAt": activatedAt,
        "expiredAt": expiredAt,
        "amount": amount,
        "deviceId": deviceId,
      };
}
