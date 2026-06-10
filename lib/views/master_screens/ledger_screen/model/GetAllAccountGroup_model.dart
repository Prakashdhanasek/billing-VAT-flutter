// To parse this JSON data, do
//
//     final getAllAccountGroup = getAllAccountGroupFromJson(jsonString);

import 'dart:convert';

List<GetAllAccountGroup> getAllAccountGroupFromJson(String str) => List<GetAllAccountGroup>.from(json.decode(str).map((x) => GetAllAccountGroup.fromJson(x)));

String getAllAccountGroupToJson(List<GetAllAccountGroup> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllAccountGroup {
    int? id;
    String? groupCode;
    String? groupName;
    int? baseGroupId;
    String? baseGroupName;
    int? category;
    DateTime? createdDate;
    dynamic modifiedDate;

    GetAllAccountGroup({
        this.id,
        this.groupCode,
        this.groupName,
        this.baseGroupId,
        this.baseGroupName,
        this.category,
        this.createdDate,
        this.modifiedDate,
    });

    factory GetAllAccountGroup.fromJson(Map<String, dynamic> json) => GetAllAccountGroup(
        id: json["id"],
        groupCode: json["groupCode"],
        groupName: json["groupName"],
        baseGroupId: json["baseGroupId"],
        baseGroupName: json["baseGroupName"],
        category: json["category"],
        createdDate: json["createdDate"] == null ? null : DateTime.parse(json["createdDate"]),
        modifiedDate: json["modifiedDate"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "groupCode": groupCode,
        "groupName": groupName,
        "baseGroupId": baseGroupId,
        "baseGroupName": baseGroupName,
        "category": category,
        "createdDate": createdDate?.toIso8601String(),
        "modifiedDate": modifiedDate,
    };
}
