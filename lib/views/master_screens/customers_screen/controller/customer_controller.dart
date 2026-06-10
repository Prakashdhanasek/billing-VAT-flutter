import 'package:drift/drift.dart' show Value;

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/update_customers_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class CustomerController extends ChangeNotifier {
  bool _isLoading = true;
  List<GetCustomersResponsetModel> _allCustomers = [];
  List<GetCustomersResponsetModel> _filteredCustomers = [];
  String _searchQuery = '';

  // Branch state
  List<Map<String, dynamic>> _branches = [];
  String? _selectedBranch;
  bool _isLoadingBranches = false;

  // Filter state
  bool _hasActiveFilters = false;

  // Getters
  bool get isLoading => _isLoading;
  List<GetCustomersResponsetModel> get filteredCustomers => _filteredCustomers;
  List<GetCustomersResponsetModel> get allCustomers => _allCustomers;
  String get searchQuery => _searchQuery;
  List<Map<String, dynamic>> get branches => _branches;
  String? get selectedBranch => _selectedBranch;
  bool get isLoadingBranches => _isLoadingBranches;
  bool get hasActiveFilters => _hasActiveFilters;

  void resetData() {
    _isLoading = false;
    _allCustomers = [];
    _filteredCustomers = [];
    _searchQuery = '';
    _branches = [];
    _selectedBranch = null;
    _isLoadingBranches = false;
    _hasActiveFilters = false;
    notifyListeners();
  }

  // Get customers from API
  Future<void> getCustomers({required BuildContext context, bool showLoader = true}) async {
    try {
      _setLoading(true);
      if (showLoader) LoaderOverlay.show(context);

      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        await _loadCustomersFromLocalDb();
        _setLoading(false);
        return;
      }

      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.get(
        ApiEndpoint.getCustomers,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _allCustomers = response
            .map((item) => GetCustomersResponsetModel.fromJson(item))
            .toList();
        _filteredCustomers = List.from(_allCustomers);
        _setLoading(false);
      } else {
        // API failed — fall back to local DB
        await _loadCustomersFromLocalDb();
        _setLoading(false);
      }
    } catch (e) {
      // Fall back to local DB on error
      await _loadCustomersFromLocalDb();
      _setLoading(false);
    } finally {
      if (showLoader) LoaderOverlay.hide();
    }
  }

  /// Load customers from local Drift DB (used as fallback)
  Future<void> _loadCustomersFromLocalDb() async {
    final db = AppDatabase.instance;
    final rows = await db.select(db.customers).get();
    _allCustomers = rows.map((r) => GetCustomersResponsetModel(
      id: r.id,
      name: r.name,
      customersId: r.customersId,
      mobileNumber: r.mobileNumber,
      email: r.email,
      location: r.location,
      outstandingBalance: r.balance,
      totalPurchases: r.totalPurchases,
      creditLimit: r.creditLimit,
      openingBalance: r.openingBalance,
      gstin: r.gstin,
      branchId: r.branchId,
    )).toList();
    _filteredCustomers = List.from(_allCustomers);
  }

  //Add Customer
  Future<void> addCustomer({
    required BuildContext context,
    required AddCustomersRequestModel customerData,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        // Generate sequential code: count existing rows then format as CUST001, CUST002, etc.
        final existing = await db.select(db.customers).get();
        final nextNum = existing.length + 1;
        final code = 'CUST${nextNum.toString().padLeft(3, '0')}';
        await db.into(db.customers).insert(
          CustomersCompanion(
            name: Value(customerData.name ?? ''),
            customersId: Value(code),
            mobileNumber: Value(customerData.mobileNumber),
            email: Value(customerData.email),
            location: Value(customerData.location),
            areaId: Value(customerData.areaId),
            creditLimit: Value(customerData.creditLimit?.toDouble() ?? 0.0),
            openingBalance: Value(customerData.openingBalance?.toDouble() ?? 0.0),
            balance: Value(customerData.openingBalance?.toDouble() ?? 0.0),
            gstin: Value(customerData.gstin),
            branchId: Value(customerData.branchId),
          ),
        );
        NotifySnackBar.show('Customer added successfully', SnackBarType.Success);
        await getCustomers(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to add customer: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.getCustomers,
        body: customerData.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        // API returns 400 with a payload like { success: false, message: "..." }
        bool success = true;
        String? message;

        if (response is Map) {
          message = response['message']?.toString();
          final dynamic successValue = response['success'];
          if (successValue is bool) success = successValue;
        }

        if (!success) {
          NotifySnackBar.show(
            message ?? "Failed to add customer",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Customer added successfully",
            SnackBarType.Success,
          );
          await getCustomers(context: context);
        }

        _setLoading(false);
      } else {
        NotifySnackBar.show("Failed to add customer", SnackBarType.Fail);
        _setLoading(false);
      }
    } catch (e) {
      String errorMessage = "Error adding customer";
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          errorMessage = data['message'];
        } else if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(
        errorMessage,
        SnackBarType.Fail,
      );
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  //Update Customer
  Future<void> updateCustomer({
    required BuildContext context,
    required UpdateCustomersRequestModel customerData,
    required String customerId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final int? localId = int.tryParse(customerId);
        if (localId == null) {
          NotifySnackBar.show('Invalid customer ID', SnackBarType.Fail);
          return;
        }
        final db = AppDatabase.instance;
        await (db.update(db.customers)
              ..where((t) => t.id.equals(localId)))
            .write(
          CustomersCompanion(
            name: Value(customerData.name ?? ''),
            mobileNumber: Value(customerData.mobileNumber),
            email: Value(customerData.email),
            location: Value(customerData.location),
            areaId: Value(customerData.areaId),
            creditLimit: Value(customerData.creditLimit?.toDouble() ?? 0.0),
            openingBalance: Value(customerData.openingBalance?.toDouble() ?? 0.0),
            gstin: Value(customerData.gstin),
          ),
        );
        NotifySnackBar.show('Customer updated successfully', SnackBarType.Success);
        await getCustomers(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to update customer: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.put(
        ApiEndpoint.updateCustomer + customerId,
        body: customerData.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        // API returns 400 with a payload like { success: false, message: "..." }
        bool success = true;
        String? message;

        if (response is Map) {
          message = response['message']?.toString();
          final dynamic successValue = response['success'];
          if (successValue is bool) success = successValue;
        }

        if (!success) {
          NotifySnackBar.show(
            message ?? "Failed to update customer",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Customer updated successfully",
            SnackBarType.Success,
          );
          await getCustomers(context: context);
        }

        _setLoading(false);
      } else {
        NotifySnackBar.show("Failed to update customer", SnackBarType.Fail);
        _setLoading(false);
      }
    } catch (e) {
      String errorMessage = "Error updating customer";
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          errorMessage = data['message'];
        } else if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(
        errorMessage,
        SnackBarType.Fail,
      );
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Refresh customers
  Future<void> refreshCustomers({required BuildContext context}) async {
    await getCustomers(context: context);
  }

  // Search customers
  void searchCustomers(String query) {
    _searchQuery = query.toLowerCase();
    _applyFilters();
  }

  // Apply both search and branch filters
  void _applyFilters() {
    List<GetCustomersResponsetModel> result = List.from(_allCustomers);

    // Apply branch filter
    if (_selectedBranch != null && _selectedBranch != 'all') {
      result = result
          .where((customer) => customer.branchId?.toString() == _selectedBranch)
          .toList();
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      result = result
          .where(
            (customer) =>
                (customer.name?.toLowerCase().contains(_searchQuery) ??
                    false) ||
                (customer.customersId?.toLowerCase().contains(_searchQuery) ??
                    false) ||
                (customer.email?.toLowerCase().contains(_searchQuery) ?? false),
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

  // Delete customer
  Future<void> deleteCustomer({
    required String customerId,
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final int? localId = int.tryParse(customerId);
        if (localId == null) {
          NotifySnackBar.show('Invalid customer ID', SnackBarType.Fail);
          return;
        }
        final db = AppDatabase.instance;
        await (db.delete(db.customers)
              ..where((t) => t.id.equals(localId)))
            .go();
        NotifySnackBar.show('Customer deleted successfully', SnackBarType.Success);
        await getCustomers(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to delete customer: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        '${ApiEndpoint.getCustomers}/$customerId',
        requiresAuth: true,
      );

      if (response != null) {
        NotifySnackBar.show(
          "Customer deleted successfully",
          SnackBarType.Success,
        );
        _setLoading(false);
        await getCustomers(context: context);
      } else {
        NotifySnackBar.show("Failed to delete customer", SnackBarType.Fail);
        _setLoading(false);
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error deleting customer: ${e.toString()}",
        SnackBarType.Fail,
      );
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Load branches from API
  Future<void> loadBranches() async {
    if (OfflineManager.isOffline) {
      _branches = [{'id': 'all', 'name': 'All Branches'}];
      notifyListeners();
      return;
    }
    try {
      _isLoadingBranches = true;
      notifyListeners();

      ApiProvider apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getBranch,
        requiresAuth: true,
      );

      // Build branches list with "All Branches" option
      _branches = [
        {'id': 'all', 'name': 'All Branches'}
      ];

      if (response != null) {
        List<dynamic> branchList = [];

        // Handle wrapped response with 'branches' array
        if (response is Map && response['branches'] is List) {
          branchList = response['branches'] as List;
        } 
        // Handle direct array response
        else if (response is List) {
          branchList = response;
        }

        for (var branch in branchList) {
          _branches.add({
            'id': branch['id']?.toString() ?? '',
            'name': branch['branchName']?.toString() ?? 'Unknown Branch',
          });
        }
      }

      _isLoadingBranches = false;
      notifyListeners();
    } catch (e) {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  // Select branch
  void selectBranch(String? branchId) {
    _selectedBranch = branchId;
    _hasActiveFilters = branchId != null && branchId != 'all';
    _applyFilters();
  }

  // Apply filters from dialog
  void applyFilters({String? branch}) {
    _selectedBranch = branch;
    _hasActiveFilters = branch != null && branch != 'all';
    _applyFilters();
  }

  // Clear all filters
  void clearFilters() {
    _selectedBranch = null;
    _searchQuery = '';
    _hasActiveFilters = false;
    _filteredCustomers = List.from(_allCustomers);
    notifyListeners();
  }
}
