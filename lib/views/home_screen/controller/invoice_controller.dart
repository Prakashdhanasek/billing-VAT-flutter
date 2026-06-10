import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:accounting_flutter/model/response_model/invoice_response_model/invoice_list_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class InvoiceController extends ChangeNotifier {
  final ApiProvider _apiProvider = ApiProvider();

  // State
  bool _isLoading = false;
  bool _isLoadingBranches = false;
  List<InvoiceListResponseModel> _allInvoices = [];
  List<InvoiceListResponseModel> _filteredInvoices = [];
  List<Map<String, dynamic>> _branches = [];
  String? _selectedBranchId;
  String _searchQuery = '';
  DateTime? _fromDate;
  DateTime? _toDate;

  // Getters
  bool get isLoading => _isLoading;
  bool get isLoadingBranches => _isLoadingBranches;
  List<InvoiceListResponseModel> get invoices => _filteredInvoices;
  List<InvoiceListResponseModel> get allInvoices => _allInvoices;
  List<Map<String, dynamic>> get branches => _branches;
  String? get selectedBranchId => _selectedBranchId;
  String get searchQuery => _searchQuery;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  // Check if any filter is active
  bool get hasActiveFilters =>
      _selectedBranchId != null || _fromDate != null || _toDate != null;

  void resetData() {
    _isLoading = false;
    _isLoadingBranches = false;
    _allInvoices = [];
    _filteredInvoices = [];
    _branches = [];
    _selectedBranchId = null;
    _searchQuery = '';
    _fromDate = null;
    _toDate = null;
    notifyListeners();
  }

  // Fetch all invoices
  Future<void> fetchInvoices({
    required BuildContext context,
    bool showLoader = true,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        notifyListeners();

        final db = AppDatabase.instance;

        // Build query on SalesHeaders
        final query = db.select(db.salesHeaders);

        // Apply branch filter
        if (_selectedBranchId != null) {
          final bid = int.tryParse(_selectedBranchId!);
          if (bid != null) {
            query.where((s) => s.branchId.equals(bid));
          }
        }

        // Apply date filters (using createdAt which is always set)
        if (_fromDate != null) {
          query.where((s) => s.createdAt.isBiggerOrEqualValue(_fromDate!));
        }
        if (_toDate != null) {
          final endOfDay = _toDate!.add(const Duration(days: 1));
          query.where((s) => s.createdAt.isSmallerThanValue(endOfDay));
        }

        // Order by newest first
        query.orderBy([(s) => OrderingTerm.desc(s.createdAt)]);

        final rows = await query.get();

        // Build customer name lookup
        final customerIds = rows.where((r) => r.customerId != null && r.customerId != 0).map((r) => r.customerId!).toSet();
        final customerMap = <int, String>{};
        if (customerIds.isNotEmpty) {
          final customers = await (db.select(db.customers)
            ..where((c) => c.id.isIn(customerIds)))
            .get();
          for (final c in customers) {
            customerMap[c.id] = c.name;
          }
        }

        _allInvoices = rows.map((r) => InvoiceListResponseModel(
          id: r.id,
          customerId: r.customerId,
          customerName: r.customerId != null && r.customerId != 0
              ? (customerMap[r.customerId] ?? 'Customer')
              : 'Walk-In',
          invoiceNumber: r.invoiceNumber,
          date: r.invoiceDate?.toIso8601String(),
          totalAmount: r.total,
        )).toList();
        _filteredInvoices = List.from(_allInvoices);
        _applyFilters();

        _isLoading = false;
        notifyListeners();
      } catch (e) {
        _isLoading = false;
        _allInvoices = [];
        _filteredInvoices = [];
        notifyListeners();
      }
      return;
    }
    try {
      if (showLoader) {
        _isLoading = true;
        LoaderOverlay.show(context);
      }
      notifyListeners();

      // Build query string with filters
      String endpoint = ApiEndpoint.invoice;
      List<String> queryParams = [];

      if (_fromDate != null) {
        final formatted =
            '${_fromDate!.year}-${_fromDate!.month.toString().padLeft(2, '0')}-${_fromDate!.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formatted');
      }
      if (_toDate != null) {
        final formatted =
            '${_toDate!.year}-${_toDate!.month.toString().padLeft(2, '0')}-${_toDate!.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formatted');
      }
      if (_selectedBranchId != null) {
        queryParams.add('branchId=$_selectedBranchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Invoice API endpoint: $endpoint');

      final response = await _apiProvider.get(
        endpoint,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _allInvoices = response
            .map((item) => InvoiceListResponseModel.fromJson(item))
            .toList();
        _applyFilters();
      } else {
        _allInvoices = [];
        _filteredInvoices = [];
      }

      if (showLoader) {
        LoaderOverlay.hide();
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (showLoader) {
        LoaderOverlay.hide();
      }
      _isLoading = false;
      notifyListeners();
      NotifySnackBar.show('Failed to load invoices', SnackBarType.Fail);
    }
  }

  // Fetch branches and auto-select first branch
  Future<void> loadBranches() async {
    if (OfflineManager.isOffline) {
      try {
        _isLoadingBranches = true;
        notifyListeners();

        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);
        final localBranches = await dao.getAllBranches();

        _branches = localBranches.map((b) => <String, dynamic>{
          'id': b.id.toString(),
          'name': b.branchName ?? 'Unknown Branch',
        }).toList();

        // Auto-select current branch or first
        if (_selectedBranchId == null && _branches.isNotEmpty) {
          final currentBranchId = await SecureStorage.getBranchId();
          if (currentBranchId != null && currentBranchId.isNotEmpty) {
            _selectedBranchId = currentBranchId;
          } else {
            _selectedBranchId = _branches.first['id']?.toString();
          }
        }

        _isLoadingBranches = false;
        notifyListeners();
      } catch (e) {
        _isLoadingBranches = false;
        notifyListeners();
      }
      return;
    }
    try {
      _isLoadingBranches = true;
      notifyListeners();

      final response = await _apiProvider.get(
        ApiEndpoint.getBranch,
        requiresAuth: true,
      );

      _branches = [];

      if (response != null) {
        List<dynamic> branchList = [];

        if (response is Map &&
            (response['branch'] is List || response['branches'] is List)) {
          branchList = (response['branch'] is List)
              ? response['branch']
              : response['branches'];
        } else if (response is List) {
          branchList = response;
        }

        for (var branch in branchList) {
          if (branch is Map) {
            _branches.add({
              'id': branch['id']?.toString() ?? '',
              'name': branch['branchName']?.toString() ?? 'Unknown Branch',
            });
          }
        }

        // Auto-select first branch if not already selected
        if (_selectedBranchId == null && _branches.isNotEmpty) {
          _selectedBranchId = _branches.first['id']?.toString();
        }
      }

      _isLoadingBranches = false;
      notifyListeners();
    } catch (e) {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  // Select branch filter
  void selectBranch(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // Set date filters
  void setFilterDates({DateTime? fromDate, DateTime? toDate}) {
    _fromDate = fromDate;
    _toDate = toDate;
    notifyListeners();
  }

  // Search invoices
  void searchInvoices(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // Apply local filters (search only — date/branch handled by API)
  void _applyFilters() {
    _filteredInvoices = List.from(_allInvoices);

    // Search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      _filteredInvoices = _filteredInvoices.where((invoice) {
        return (invoice.invoiceNumber?.toLowerCase().contains(query) ?? false) ||
            (invoice.totalAmount?.toString().contains(query) ?? false) ||
            (invoice.date?.contains(query) ?? false);
      }).toList();
    }
  }

  // Clear all filters and reset to defaults (current branch, today's date at midnight)
  void clearFilters() {
    _selectedBranchId = _branches.isNotEmpty ? _branches.first['id']?.toString() : null;
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, now.day);
    _toDate = DateTime(now.year, now.month, now.day);
    _searchQuery = '';
    _filteredInvoices = List.from(_allInvoices);
    notifyListeners();
  }

  // Initialize default filters (first branch + today's date)
  void initDefaults() {
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, now.day);
    _toDate = DateTime(now.year, now.month, now.day);
    if (_branches.isNotEmpty && _selectedBranchId == null) {
      _selectedBranchId = _branches.first['id']?.toString();
    }
    notifyListeners();
  }

  // Reset
  void resetAll() {
    _allInvoices = [];
    _filteredInvoices = [];
    _branches = [];
    _selectedBranchId = null;
    _searchQuery = '';
    _fromDate = null;
    _toDate = null;
    _isLoading = false;
    _isLoadingBranches = false;
    notifyListeners();
  }

  // Delete invoice by ID
  Future<bool> deleteInvoice({
    required BuildContext context,
    required int invoiceId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      LoaderOverlay.show(context);

      final response = await _apiProvider.delete(
        '${ApiEndpoint.deletePosSale}$invoiceId',
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        NotifySnackBar.show(
          'Invoice deleted successfully',
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show(
          'Failed to delete invoice',
          SnackBarType.Fail,
        );
        return false;
      }
    } catch (e) {
      log('Error deleting invoice: $e');
      LoaderOverlay.hide();
      NotifySnackBar.show(
        'Error deleting invoice: ${e.toString()}',
        SnackBarType.Fail,
      );
      return false;
    }
  }
}
