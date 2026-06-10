class TableStatusResponseModel {
  int? id;
  String? tableNo;
  String? tableName;
  String? tableType;
  String? status;
  int? totalKots;
  List<TableStatusKot>? kots;

  TableStatusResponseModel({
    this.id,
    this.tableNo,
    this.tableName,
    this.tableType,
    this.status,
    this.totalKots,
    this.kots,
  });

  TableStatusResponseModel.fromJson(Map<String, dynamic> json) {
    if (json["id"] is num) {
      id = (json["id"] as num).toInt();
    }
    if (json["tableNo"] is String) {
      tableNo = json["tableNo"];
    }
    if (json["tableName"] is String) {
      tableName = json["tableName"];
    }
    if (json["tableType"] is String) {
      tableType = json["tableType"];
    }
    if (json["status"] is String) {
      status = json["status"];
    }
    if (json["totalKots"] is num) {
      totalKots = (json["totalKots"] as num).toInt();
    }
    if (json["kots"] is List) {
      kots = (json["kots"] as List)
          .map((e) => TableStatusKot.fromJson(e))
          .toList();
    }
  }

  /// Convenience getter: kotNo from the first KOT entry
  String? get kotNo => kots != null && kots!.isNotEmpty ? kots!.first.kotNo : null;

  /// Convenience getter: minutesElapsed from the first KOT entry
  int? get minutesElapsed =>
      kots != null && kots!.isNotEmpty ? kots!.first.minutesElapsed : null;

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["id"] = id;
    data["tableNo"] = tableNo;
    data["tableName"] = tableName;
    data["tableType"] = tableType;
    data["status"] = status;
    data["totalKots"] = totalKots;
    data["kots"] = kots?.map((e) => e.toJson()).toList();
    return data;
  }

  static List<TableStatusResponseModel> fromJsonList(List<dynamic> jsonList) {
    return jsonList
        .map((e) => TableStatusResponseModel.fromJson(e))
        .toList();
  }
}

class TableStatusKot {
  String? kotNo;
  String? status;
  int? minutesElapsed;
  String? createdAt;

  TableStatusKot({
    this.kotNo,
    this.status,
    this.minutesElapsed,
    this.createdAt,
  });

  TableStatusKot.fromJson(Map<String, dynamic> json) {
    if (json["kotNo"] is String) {
      kotNo = json["kotNo"];
    }
    if (json["status"] is String) {
      status = json["status"];
    }
    if (json["minutesElapsed"] is num) {
      minutesElapsed = (json["minutesElapsed"] as num).toInt();
    }
    if (json["createdAt"] is String) {
      createdAt = json["createdAt"];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data["kotNo"] = kotNo;
    data["status"] = status;
    data["minutesElapsed"] = minutesElapsed;
    data["createdAt"] = createdAt;
    return data;
  }
}
