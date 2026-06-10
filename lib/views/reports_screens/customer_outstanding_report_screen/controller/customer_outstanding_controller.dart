import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_oustandinglist_modal.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_by_id_outstatnding_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CustomerOutstandingController extends ChangeNotifier {
  bool _isLoading = false;
  CustomerOutstandingListModel? _outstandingData;
  List<OutstandingCustomer> _filteredCustomers = [];
  String _searchQuery = '';

  // Outstanding detail data
  CustomerByIdOutstandingResponseModel? _outstandingDetail;
  List<OutstandingTransaction> _filteredTransactions = [];
  String _transactionSearchQuery = '';

  // Getters
  bool get isLoading => _isLoading;
  CustomerOutstandingListModel? get outstandingData => _outstandingData;
  List<OutstandingCustomer> get filteredCustomers => _filteredCustomers;
  num get totalCreditAmount => _outstandingData?.totalCreditAmount ?? 0;
  num get totalOutstandingAmount => _outstandingData?.totalOutstandingAmount ?? 0;

  // Outstanding detail getters
  CustomerByIdOutstandingResponseModel? get outstandingDetail => _outstandingDetail;
  List<OutstandingTransaction> get filteredTransactions => _filteredTransactions;
  num get detailTotalOutstanding => _outstandingDetail?.totalOutstandingAmount ?? 0;
  num get detailTotalCreditAmount => _outstandingDetail?.totalCreditAmount ?? 0;
  int get detailTotalCustomers => _outstandingDetail?.totalCustomers ?? 0;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _outstandingData = null;
    _filteredCustomers = [];
    _searchQuery = '';
    _outstandingDetail = null;
    _filteredTransactions = [];
    _transactionSearchQuery = '';
    notifyListeners();
  }

  // Get outstanding customers list from API or local DB
  Future<void> getOutstandingCustomers({required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      try {
        _setLoading(true);
        final db = AppDatabase.instance;

        // Query SalesHeaders where paymentStatus is unpaid or partial, grouped by customerId
        final sales = await (db.select(db.salesHeaders)
          ..where((s) => s.paymentStatus.isIn([PaymentStatus.unpaid.index, PaymentStatus.partial.index]))
          ..where((s) => s.customerId.isBiggerThanValue(0)))
          .get();

        // Group by customerId and aggregate
        final Map<int, double> customerTotals = {};
        final Map<int, double> customerBalances = {};
        for (final sale in sales) {
          final cid = sale.customerId ?? 0;
          if (cid <= 0) continue;
          customerTotals[cid] = (customerTotals[cid] ?? 0) + (sale.total ?? 0);
          customerBalances[cid] = (customerBalances[cid] ?? 0) + sale.balanceAmount;
        }

        // Build OutstandingCustomer list by looking up customer names
        final List<OutstandingCustomer> customers = [];
        num totalCredit = 0;
        num totalOutstanding = 0;

        for (final entry in customerBalances.entries) {
          final customerRow = await (db.select(db.customers)
            ..where((c) => c.id.equals(entry.key)))
            .getSingleOrNull();
          final creditAmt = customerTotals[entry.key] ?? 0;
          final outstandingAmt = entry.value;
          totalCredit += creditAmt;
          totalOutstanding += outstandingAmt;

          customers.add(OutstandingCustomer(
            id: entry.key,
            customerId: entry.key,
            customerName: customerRow?.name ?? 'Unknown',
            customerCode: customerRow?.customersId ?? '#${entry.key}',
            totalCreditAmount: creditAmt,
            totalOutstandingAmount: outstandingAmt,
          ));
        }

        _outstandingData = CustomerOutstandingListModel(
          totalCreditAmount: totalCredit,
          totalOutstandingAmount: totalOutstanding,
          customers: customers,
        );
        _filteredCustomers = List.from(customers);
        _setLoading(false);
      } catch (e) {
        _outstandingData = null;
        _filteredCustomers = [];
        _setLoading(false);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.get(
        ApiEndpoint.customerOutstatngList,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _outstandingData = CustomerOutstandingListModel.fromJson(response);
        _filteredCustomers = List.from(_outstandingData?.customers ?? []);
        _setLoading(false);
      } else {
        _outstandingData = null;
        _filteredCustomers = [];
        _setLoading(false);
        NotifySnackBar.show("No data found", SnackBarType.Fail);
      }
    } catch (e) {
      _outstandingData = null;
      _filteredCustomers = [];
      _setLoading(false);
      NotifySnackBar.show(
        "Failed to fetch outstanding customers: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Refresh outstanding customers
  Future<void> refreshOutstandingCustomers({required BuildContext context}) async {
    await getOutstandingCustomers(context: context);
  }

  // Search customers
  void searchCustomers(String query) {
    _searchQuery = query.toLowerCase();
    _applyFilters();
  }

  // Apply search filter
  void _applyFilters() {
    List<OutstandingCustomer> result = List.from(_outstandingData?.customers ?? []);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      result = result
          .where(
            (customer) =>
                (customer.customerName?.toLowerCase().contains(_searchQuery) ?? false) ||
                (customer.customerCode?.toLowerCase().contains(_searchQuery) ?? false),
          )
          .toList();
    }

    _filteredCustomers = result;
    notifyListeners();
  }

  // Clear search
  void clearSearch() {
    _searchQuery = '';
    _applyFilters();
  }

  // Clear all data
  void clearData() {
    _outstandingData = null;
    _filteredCustomers = [];
    _searchQuery = '';
    notifyListeners();
  }

  // ========== Outstanding Detail Methods ==========

  // Get outstanding transactions by customer ID
  Future<void> getOutstandingByCustomerId({
    required BuildContext context,
    required int customerId,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _setLoading(true);
        final db = AppDatabase.instance;
        final dateFormat = DateFormat('yyyy-MM-dd');

        // Query SalesHeaders for this customer with unpaid/partial status
        var query = db.select(db.salesHeaders)
          ..where((s) => s.customerId.equals(customerId))
          ..where((s) => s.paymentStatus.isIn([PaymentStatus.unpaid.index, PaymentStatus.partial.index]));

        final sales = await query.get();

        // Apply date filter in memory
        final filtered = sales.where((s) {
          if (fromDate != null && s.invoiceDate != null && s.invoiceDate!.isBefore(fromDate)) return false;
          if (toDate != null && s.invoiceDate != null && s.invoiceDate!.isAfter(toDate.add(const Duration(days: 1)))) return false;
          return true;
        }).toList();

        // Look up customer name
        final customerRow = await (db.select(db.customers)
          ..where((c) => c.id.equals(customerId)))
          .getSingleOrNull();
        final customerName = customerRow?.name ?? 'Unknown';

        // Build transactions list
        num totalOutstanding = 0;
        final List<OutstandingTransaction> transactions = [];
        int index = 1;
        for (final sale in filtered) {
          totalOutstanding += sale.balanceAmount;
          transactions.add(OutstandingTransaction(
            no: index++,
            invoiceDate: sale.invoiceDate != null ? dateFormat.format(sale.invoiceDate!) : null,
            invoiceType: 'Sale',
            invoiceNo: sale.invoiceNumber ?? sale.billNo ?? '',
            customerName: customerName,
            debitAmount: sale.total ?? 0,
            creditAmount: sale.paidAmount,
            balanceAmount: sale.balanceAmount,
          ));
        }

        _outstandingDetail = CustomerByIdOutstandingResponseModel(
          totalOutstandingAmount: totalOutstanding,
          totalCustomers: 1,
          transactions: transactions,
        );
        _filteredTransactions = List.from(transactions);
        _setLoading(false);
      } catch (e) {
        _outstandingDetail = null;
        _filteredTransactions = [];
        _setLoading(false);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      // Build query parameters
      Map<String, String> queryParams = {
        'customerId': customerId.toString(),
      };

      if (fromDate != null) {
        queryParams['fromDate'] = fromDate.toIso8601String();
      }
      if (toDate != null) {
        queryParams['toDate'] = toDate.toIso8601String();
      }

      String queryString = queryParams.entries
          .map((e) => '${e.key}=${e.value}')
          .join('&');

      final response = await apiProvider.get(
        '${ApiEndpoint.customerOutstandingById}?$queryString',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _outstandingDetail = CustomerByIdOutstandingResponseModel.fromJson(response);
        _filteredTransactions = List.from(_outstandingDetail?.transactions ?? []);
        _setLoading(false);
      } else {
        _outstandingDetail = null;
        _filteredTransactions = [];
        _setLoading(false);
        NotifySnackBar.show("No data found", SnackBarType.Fail);
      }
    } catch (e) {
      _outstandingDetail = null;
      _filteredTransactions = [];
      _setLoading(false);
      NotifySnackBar.show(
        "Failed to fetch outstanding details: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Search transactions
  void searchTransactions(String query) {
    _transactionSearchQuery = query.toLowerCase();
    _applyTransactionFilters();
  }

  // Apply transaction search filter
  void _applyTransactionFilters() {
    List<OutstandingTransaction> result = List.from(_outstandingDetail?.transactions ?? []);

    if (_transactionSearchQuery.isNotEmpty) {
      result = result
          .where(
            (transaction) =>
                (transaction.invoiceNo?.toLowerCase().contains(_transactionSearchQuery) ?? false) ||
                (transaction.invoiceType?.toLowerCase().contains(_transactionSearchQuery) ?? false) ||
                (transaction.customerName?.toLowerCase().contains(_transactionSearchQuery) ?? false),
          )
          .toList();
    }

    _filteredTransactions = result;
    notifyListeners();
  }

  // Clear transaction search
  void clearTransactionSearch() {
    _transactionSearchQuery = '';
    _applyTransactionFilters();
  }

  // Clear outstanding detail data
  void clearOutstandingDetail() {
    _outstandingDetail = null;
    _filteredTransactions = [];
    _transactionSearchQuery = '';
    notifyListeners();
  }
}
