// To parse this JSON data, do
//
//     final getAllDatewiseAnalysisReport = getAllDatewiseAnalysisReportFromJson(jsonString);

import 'dart:convert';

GetAllDatewiseAnalysisReport getAllDatewiseAnalysisReportFromJson(String str) => GetAllDatewiseAnalysisReport.fromJson(json.decode(str));

String getAllDatewiseAnalysisReportToJson(GetAllDatewiseAnalysisReport data) => json.encode(data.toJson());

class GetAllDatewiseAnalysisReport {
    DateTime? date;
    ProfitMargin? totalSales;
    ProfitMargin? profitMargin;
    List<MonthlyPerformance>? monthlyPerformance;

    GetAllDatewiseAnalysisReport({
        this.date,
        this.totalSales,
        this.profitMargin,
        this.monthlyPerformance,
    });

    factory GetAllDatewiseAnalysisReport.fromJson(Map<String, dynamic> json) => GetAllDatewiseAnalysisReport(
        date: json["date"] == null ? null : DateTime.parse(json["date"]),
        totalSales: json["totalSales"] == null ? null : ProfitMargin.fromJson(json["totalSales"]),
        profitMargin: json["profitMargin"] == null ? null : ProfitMargin.fromJson(json["profitMargin"]),
        monthlyPerformance: json["monthlyPerformance"] == null ? [] : List<MonthlyPerformance>.from(json["monthlyPerformance"]!.map((x) => MonthlyPerformance.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "date": date?.toIso8601String(),
        "totalSales": totalSales?.toJson(),
        "profitMargin": profitMargin?.toJson(),
        "monthlyPerformance": monthlyPerformance == null ? [] : List<dynamic>.from(monthlyPerformance!.map((x) => x.toJson())),
    };
}

class MonthlyPerformance {
    String? monthName;
    int? month;
    int? year;
    double? amount;

    MonthlyPerformance({
        this.monthName,
        this.month,
        this.year,
        this.amount,
    });

    factory MonthlyPerformance.fromJson(Map<String, dynamic> json) => MonthlyPerformance(
        monthName: json["monthName"],
        month: json["month"],
        year: json["year"],
        amount: json["amount"]?.toDouble(),
    );

    Map<String, dynamic> toJson() => {
        "monthName": monthName,
        "month": month,
        "year": year,
        "amount": amount,
    };
}

class ProfitMargin {
    double? amount;
    int? percentageVsLastQuarter;
    String? comparisonText;
    List<GraphDatum>? graphData;

    ProfitMargin({
        this.amount,
        this.percentageVsLastQuarter,
        this.comparisonText,
        this.graphData,
    });

    factory ProfitMargin.fromJson(Map<String, dynamic> json) => ProfitMargin(
        amount: json["amount"]?.toDouble(),
        percentageVsLastQuarter: json["percentageVsLastQuarter"],
        comparisonText: json["comparisonText"],
        graphData: json["graphData"] == null ? [] : List<GraphDatum>.from(json["graphData"]!.map((x) => GraphDatum.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "amount": amount,
        "percentageVsLastQuarter": percentageVsLastQuarter,
        "comparisonText": comparisonText,
        "graphData": graphData == null ? [] : List<dynamic>.from(graphData!.map((x) => x.toJson())),
    };
}

class GraphDatum {
    DateTime? date;
    String? dayName;
    double? value;

    GraphDatum({
        this.date,
        this.dayName,
        this.value,
    });

    factory GraphDatum.fromJson(Map<String, dynamic> json) => GraphDatum(
        date: json["date"] == null ? null : DateTime.parse(json["date"]),
        dayName: json["dayName"],
        value: json["value"]?.toDouble(),
    );

    Map<String, dynamic> toJson() => {
        "date": date?.toIso8601String(),
        "dayName": dayName,
        "value": value,
    };
}
