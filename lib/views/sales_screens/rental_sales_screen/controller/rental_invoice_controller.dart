import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/model/rental_invoice_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RentalInvoiceController extends ChangeNotifier {
  bool _isLoading = false;
  List<RentalInvoiceItem> _items = [];
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _branchId;

  bool get isLoading => _isLoading;
  List<RentalInvoiceItem> get items => _items;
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

  Future<void> fetchRentalInvoices({required BuildContext context}) async {
    if (_fromDate == null || _toDate == null || _branchId == null) {
      NotifySnackBar.show(
          'Please select date range and branch', SnackBarType.Fail);
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final fromDate = DateFormat('yyyy-MM-dd').format(_fromDate!);
      final toDate = DateFormat('yyyy-MM-dd').format(_toDate!);
      final endpoint =
          '${ApiEndpoint.rentalSaleInvoice}?branchId=$_branchId&fromDate=$fromDate&toDate=$toDate';

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is List) {
        _items = RentalInvoiceItem.fromJsonList(response);
      } else {
        _items = [];
      }
    } catch (_) {
      _items = [];
      NotifySnackBar.show('Failed to fetch rental invoices', SnackBarType.Fail);
    }

    _isLoading = false;
    notifyListeners();
  }
}
