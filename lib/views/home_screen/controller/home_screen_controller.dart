import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/home_screen/model/GetDailySummary_model.dart';
import 'package:accounting_flutter/views/home_screen/model/GetStoreCompletion_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:flutter/material.dart';

class HomeScreenController extends ChangeNotifier {

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Selected branch
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? id) {
    _selectedBranchId = id;
    notifyListeners();
  }

  // Store completion
  GetStoreCompletion? _storeCompletion;
  GetStoreCompletion? get storeCompletion => _storeCompletion;

  int? _storeId;
  int? get storeId => _storeId;

  /// Reset all data (call on fresh login)
  void resetData() {
    _selectedBranchId = null;
    _getdailySummary = [];
    _storeCompletion = null;
    _storeId = null;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }


  //FETCH DAILY SUMMARY


  List<GetDailySummary> _getdailySummary = [];
  List<GetDailySummary> get getdailySummary => _getdailySummary;

  Future<void> fetchDailySummary({required BuildContext context, required int branchId,required String date, }) async {
    if (OfflineManager.isOffline) {
      // Compute income/expense from local Drift data
      try {
        _isLoading = true;
        _getdailySummary = [];
        notifyListeners();

        final db = AppDatabase.instance;
        final targetDate = DateTime.parse(date);
        final dayStart = DateTime(targetDate.year, targetDate.month, targetDate.day);
        final dayEnd = dayStart.add(const Duration(days: 1));

        // Income: sum of SalesHeaders.total for the branch and date
        final allSales = await (db.select(db.salesHeaders)
              ..where((s) => s.branchId.equals(branchId)))
            .get();
        final salesTotal = allSales
            .where((s) =>
                s.billDates != null &&
                !s.billDates!.isBefore(dayStart) &&
                s.billDates!.isBefore(dayEnd))
            .fold<double>(0, (sum, s) => sum + (s.total ?? 0));

        // Deduct sales returns from income
        final allReturns = await (db.select(db.salesReturnHeaders)
              ..where((r) => r.branchId.equals(branchId)))
            .get();
        final returnsTotal = allReturns
            .where((r) =>
                !r.returnDate.isBefore(dayStart) &&
                r.returnDate.isBefore(dayEnd))
            .fold<double>(0, (sum, r) => sum + r.totalAmount);

        final incomeTotal = salesTotal - returnsTotal;

        // Expense: sum of PurchaseHeaders.grandTotal for the branch and date
        final allPurchases = await (db.select(db.purchaseHeaders)
              ..where((p) => p.branchId.equals(branchId)))
            .get();
        final expenseTotal = allPurchases
            .where((p) =>
                !p.createdDate.isBefore(dayStart) &&
                p.createdDate.isBefore(dayEnd))
            .fold<double>(0, (sum, p) => sum + p.grandTotal);

        _getdailySummary = [
          GetDailySummary(
            income: Expense(amount: incomeTotal, percentage: 0, uptrend: true),
            expense: Expense(amount: expenseTotal, percentage: 0, uptrend: true),
          ),
        ];
      } catch (e) {
        log('fetchDailySummary offline error: $e');
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getdailySummary = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Reports/DailySummary?branchId=$branchId&date=$date", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getdailySummary = [getDailySummaryFromJson(jsonString)];

      log("_getdailySummary count ---> ${_getdailySummary.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getdailySummary error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }



  //FETCH STORE ID FROM SECURE STORAGE

  Future<void> fetchStoreId({required BuildContext context}) async {
    try {
      final storedId = await SecureStorage.getStoreId();
      if (storedId != null) {
        _storeId = int.tryParse(storedId);
        log("Store ID from storage ---> $_storeId");
        notifyListeners();
      } else {
        log("Store ID not found in storage");
      }
    } catch (e) {
      log("fetchStoreId error ---> $e");
    }
  }


  //FETCH STORE COMPLETION

  Future<void> fetchStoreCompletion({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    // Always fetch fresh store ID to avoid stale ID from previous session
    await fetchStoreId(context: context);
    if (_storeId == null) return;

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/StoreSetup/$_storeId/completion",
        requiresAuth: true,
      );

      if (response != null) {
        final jsonString = jsonEncode(response);
        _storeCompletion = getStoreCompletionFromJson(jsonString);
        log("Store completion ---> ${_storeCompletion?.percentage}%");
      }
    } catch (e) {
      log("fetchStoreCompletion error ---> $e");
    } finally {
      notifyListeners();
    }
  }


}