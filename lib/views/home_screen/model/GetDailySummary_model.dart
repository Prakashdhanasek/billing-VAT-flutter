// To parse this JSON data, do
//
//     final getDailySummary = getDailySummaryFromJson(jsonString);

import 'dart:convert';

GetDailySummary getDailySummaryFromJson(String str) => GetDailySummary.fromJson(json.decode(str));

String getDailySummaryToJson(GetDailySummary data) => json.encode(data.toJson());

class GetDailySummary {
    Expense? income;
    Expense? expense;

    GetDailySummary({
        this.income,
        this.expense,
    });

    factory GetDailySummary.fromJson(Map<String, dynamic> json) => GetDailySummary(
        income: json["income"] == null ? null : Expense.fromJson(json["income"]),
        expense: json["expense"] == null ? null : Expense.fromJson(json["expense"]),
    );

    Map<String, dynamic> toJson() => {
        "income": income?.toJson(),
        "expense": expense?.toJson(),
    };
}

class Expense {
    double? amount;
    double? percentage;
    bool? uptrend;

    Expense({
        this.amount,
        this.percentage,
        this.uptrend,
    });

    factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        amount: json["amount"]?.toDouble(),
        percentage: json["percentage"]?.toDouble(),
        uptrend: json["uptrend"],
    );

    Map<String, dynamic> toJson() => {
        "amount": amount,
        "percentage": percentage,
        "uptrend": uptrend,
    };
}
