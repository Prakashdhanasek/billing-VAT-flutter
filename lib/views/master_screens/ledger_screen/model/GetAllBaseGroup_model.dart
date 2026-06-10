// To parse this JSON data, do
//
//     final getAllBaseGroup = getAllBaseGroupFromJson(jsonString);

import 'dart:convert';

List<GetAllBaseGroup> getAllBaseGroupFromJson(String str) => List<GetAllBaseGroup>.from(json.decode(str).map((x) => GetAllBaseGroup.fromJson(x)));

String getAllBaseGroupToJson(List<GetAllBaseGroup> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetAllBaseGroup {
    int? id;
    String? name;

    GetAllBaseGroup({
        this.id,
        this.name,
    });

    factory GetAllBaseGroup.fromJson(Map<String, dynamic> json) => GetAllBaseGroup(
        id: json["id"],
        name: json["name"] ?? json["groupName"],
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
    };
}
