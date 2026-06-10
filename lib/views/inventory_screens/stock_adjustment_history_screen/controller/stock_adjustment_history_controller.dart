import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_adjustment_history_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StockAdjustmentHistoryController extends ChangeNotifier {
  bool _isLoading = false;
  List<StockAdjustmentHistoryItem> _items = [];
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _branchId;

  bool get isLoading => _isLoading;
  List<StockAdjustmentHistoryItem> get items => _items;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;
  int? get branchId => _branchId;

  bool get hasActiveFilters =>
      _fromDate != null || _toDate != null || _branchId != null;

  void resetData() {
    _isLoading = false;
    _items = [];
    _fromDate = null;
    _toDate = null;
    _branchId = null;
    notifyListeners();
  }

  void setFilters({
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
  }) {
    _fromDate = fromDate;
    _toDate = toDate;
    _branchId = branchId;
    notifyListeners();
  }

  Future<void> fetchStockAdjustmentHistory({required BuildContext context}) async {
    if (_fromDate == null || _toDate == null || _branchId == null) {
      NotifySnackBar.show('Please select date range and branch', SnackBarType.Fail);
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final fromDate = DateFormat('yyyy-MM-dd').format(_fromDate!);
      final toDate = DateFormat('yyyy-MM-dd').format(_toDate!);
      final endpoint =
          '${ApiEndpoint.stockAdjustmentHistory}?branchId=$_branchId&fromDate=$fromDate&toDate=$toDate';

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        final model = StockAdjustmentHistoryModel.fromJson(response);
        if (model.success == true) {
          _items = model.data ?? [];
        } else {
          _items = [];
          NotifySnackBar.show('No stock adjustment history found', SnackBarType.Fail);
        }
      } else {
        _items = [];
        NotifySnackBar.show('No stock adjustment history found', SnackBarType.Fail);
      }
    } catch (_) {
      _items = [];
      NotifySnackBar.show('Failed to fetch stock adjustment history', SnackBarType.Fail);
    }

    _isLoading = false;
    notifyListeners();
  }
}
