// To parse this JSON data, do
//
//     final getStoreCompletion = getStoreCompletionFromJson(jsonString);

import 'dart:convert';

GetStoreCompletion getStoreCompletionFromJson(String str) => GetStoreCompletion.fromJson(json.decode(str));

String getStoreCompletionToJson(GetStoreCompletion data) => json.encode(data.toJson());

class GetStoreCompletion {
    int? percentage;
    int? completedFields;
    int? totalFields;
    List<CompletionField>? fields;

    GetStoreCompletion({
        this.percentage,
        this.completedFields,
        this.totalFields,
        this.fields,
    });

    factory GetStoreCompletion.fromJson(Map<String, dynamic> json) => GetStoreCompletion(
        percentage: json["percentage"],
        completedFields: json["completedFields"],
        totalFields: json["totalFields"],
        fields: json["fields"] == null ? null : List<CompletionField>.from(json["fields"]!.map((x) => CompletionField.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "percentage": percentage,
        "completedFields": completedFields,
        "totalFields": totalFields,
        "fields": fields == null ? null : List<dynamic>.from(fields!.map((x) => x.toJson())),
    };
}

class CompletionField {
    String? name;
    bool? completed;

    CompletionField({
        this.name,
        this.completed,
    });

    factory CompletionField.fromJson(Map<String, dynamic> json) => CompletionField(
        name: json["name"],
        completed: json["completed"],
    );

    Map<String, dynamic> toJson() => {
        "name": name,
        "completed": completed,
    };
}
