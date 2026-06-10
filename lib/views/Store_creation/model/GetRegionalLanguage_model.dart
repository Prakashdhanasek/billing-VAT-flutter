// To parse this JSON data, do
//
//     final getRegionalLanguage = getRegionalLanguageFromJson(jsonString);

import 'dart:convert';

List<GetRegionalLanguage> getRegionalLanguageFromJson(String str) => List<GetRegionalLanguage>.from(json.decode(str).map((x) => GetRegionalLanguage.fromJson(x)));

String getRegionalLanguageToJson(List<GetRegionalLanguage> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class GetRegionalLanguage {
    String? code;
    String? name;
    String? nativeName;

    GetRegionalLanguage({
        this.code,
        this.name,
        this.nativeName,
    });

    factory GetRegionalLanguage.fromJson(Map<String, dynamic> json) => GetRegionalLanguage(
        code: json["code"],
        name: json["name"],
        nativeName: json["nativeName"],
    );

    Map<String, dynamic> toJson() => {
        "code": code,
        "name": name,
        "nativeName": nativeName,
    };
}
