// To parse this JSON data, do
//
//     final getReferralAndEarn = getReferralAndEarnFromJson(jsonString);

import 'dart:convert';

GetReferralAndEarn getReferralAndEarnFromJson(String str) => GetReferralAndEarn.fromJson(json.decode(str));

String getReferralAndEarnToJson(GetReferralAndEarn data) => json.encode(data.toJson());

class GetReferralAndEarn {
    String? userId;
    String? fullName;
    String? inviteCode;
    int? referralCount;
    List<Referral>? referrals;

    GetReferralAndEarn({
        this.userId,
        this.fullName,
        this.inviteCode,
        this.referralCount,
        this.referrals,
    });

    factory GetReferralAndEarn.fromJson(Map<String, dynamic> json) => GetReferralAndEarn(
        userId: json["userId"],
        fullName: json["fullName"],
        inviteCode: json["inviteCode"],
        referralCount: json["referralCount"],
        referrals: json["referrals"] == null ? [] : List<Referral>.from(json["referrals"]!.map((x) => Referral.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "userId": userId,
        "fullName": fullName,
        "inviteCode": inviteCode,
        "referralCount": referralCount,
        "referrals": referrals == null ? [] : List<dynamic>.from(referrals!.map((x) => x.toJson())),
    };
}

class Referral {
    String? fullName;
    String? email;
    DateTime? joinedAt;

    Referral({
        this.fullName,
        this.email,
        this.joinedAt,
    });

    factory Referral.fromJson(Map<String, dynamic> json) => Referral(
        fullName: json["fullName"],
        email: json["email"],
        joinedAt: json["joinedAt"] == null ? null : DateTime.parse(json["joinedAt"]),
    );

    Map<String, dynamic> toJson() => {
        "fullName": fullName,
        "email": email,
        "joinedAt": joinedAt?.toIso8601String(),
    };
}
