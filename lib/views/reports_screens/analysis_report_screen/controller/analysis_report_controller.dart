import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/model/GetAllDatewiseAnalysisReport_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:flutter/material.dart';

class AnalysisReportController extends ChangeNotifier{


  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;




    //---------api get  allProduct-----------

  List<GetAllDatewiseAnalysisReport> _getAllDatewiseAnalysisReport= [];
  List<GetAllDatewiseAnalysisReport> get getAllDatewiseAnalysisReport => _getAllDatewiseAnalysisReport;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllDatewiseAnalysisReport = [];
    notifyListeners();
  }

  Future<void> fetchAllDatewiseAnalysisReport({required BuildContext context, required String date, int? branchId}) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _getAllDatewiseAnalysisReport = [];
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final selectedDate = DateTime.tryParse(date) ?? DateTime.now();
        final allSales = await db.select(db.salesHeaders).get();
        final allPurchases = await db.select(db.purchaseHeaders).get();

        // Total sales for the selected date
        final daySales = allSales.where((s) =>
            s.invoiceDate != null &&
            s.invoiceDate!.year == selectedDate.year &&
            s.invoiceDate!.month == selectedDate.month &&
            s.invoiceDate!.day == selectedDate.day);
        final totalSalesAmt = daySales.fold<double>(0.0, (sum, s) => sum + (s.total ?? 0.0));

        // Total purchases for the selected date (for profit margin)
        final dayPurchases = allPurchases.where((p) =>
            p.invoiceDate.year == selectedDate.year &&
            p.invoiceDate.month == selectedDate.month &&
            p.invoiceDate.day == selectedDate.day);
        final totalPurchaseAmt = dayPurchases.fold<double>(0.0, (sum, p) => sum + p.grandTotal);
        final profitAmt = totalSalesAmt - totalPurchaseAmt;

        // Monthly performance: last 3 months of sales
        final now = selectedDate;
        final monthlyPerformance = <MonthlyPerformance>[];
        for (int i = 0; i <= 2; i++) {
          final month = DateTime(now.year, now.month - i, 1);
          final monthSales = allSales.where((s) =>
              s.invoiceDate != null &&
              s.invoiceDate!.year == month.year &&
              s.invoiceDate!.month == month.month);
          final monthTotal = monthSales.fold<double>(0.0, (sum, s) => sum + (s.total ?? 0.0));
          const monthNames = ['January','February','March','April','May','June','July','August','September','October','November','December'];
          monthlyPerformance.add(MonthlyPerformance(
            monthName: monthNames[month.month - 1],
            month: month.month,
            year: month.year,
            amount: monthTotal,
          ));
        }

        // Graph data: last 7 days sales
        const dayNames = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
        final graphData = List.generate(7, (i) {
          final day = selectedDate.subtract(Duration(days: 6 - i));
          final daySalesAmt = allSales
              .where((s) =>
                  s.invoiceDate != null &&
                  s.invoiceDate!.year == day.year &&
                  s.invoiceDate!.month == day.month &&
                  s.invoiceDate!.day == day.day)
              .fold<double>(0.0, (sum, s) => sum + (s.total ?? 0.0));
          return GraphDatum(
            date: day,
            dayName: dayNames[day.weekday % 7],
            value: daySalesAmt,
          );
        });

        final report = GetAllDatewiseAnalysisReport(
          date: selectedDate,
          totalSales: ProfitMargin(
            amount: totalSalesAmt,
            percentageVsLastQuarter: 0,
            comparisonText: 'Offline data',
            graphData: graphData,
          ),
          profitMargin: ProfitMargin(
            amount: profitAmt,
            percentageVsLastQuarter: 0,
            comparisonText: 'Offline data',
            graphData: graphData,
          ),
          monthlyPerformance: monthlyPerformance,
        );

        _getAllDatewiseAnalysisReport = [report];
        log('Offline fetchAllDatewiseAnalysisReport date=$date totalSales=$totalSalesAmt');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchAllDatewiseAnalysisReport error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getAllDatewiseAnalysisReport = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      String url = "/api/Reports/DayWiseAnalysis?date=$date";
      if (branchId != null) {
        url += "&branchId=$branchId";
      }
      final response = await apiProvider.get(url, requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getAllDatewiseAnalysisReport = [getAllDatewiseAnalysisReportFromJson(jsonString)];

      log("_getAllDatewiseAnalysisReport count ---> ${_getAllDatewiseAnalysisReport.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllDatewiseAnalysisReport error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }



 }