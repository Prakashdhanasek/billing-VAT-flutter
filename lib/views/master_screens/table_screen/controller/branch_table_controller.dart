import 'dart:developer';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/model/branch_table_response_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class BranchTableController extends ChangeNotifier {
  bool _isLoading = false;
  BranchTableResponseModel? _branchTableData;
  List<BranchTable> _tables = [];
  List<BranchTable> _filteredTables = [];
  String _searchQuery = '';
  int? _selectedBranchId;

  // Getters
  bool get isLoading => _isLoading;
  BranchTableResponseModel? get branchTableData => _branchTableData;
  List<BranchTable> get tables => _tables;
  List<BranchTable> get filteredTables => _filteredTables;
  String get searchQuery => _searchQuery;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // Fetch tables for a branch
  Future<void> fetchBranchTables({
    required BuildContext context,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) return;
    try {
      _isLoading = true;
      notifyListeners();

      final response = await ApiProvider().get(
        '${ApiEndpoint.getBranchTables}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _branchTableData = BranchTableResponseModel.fromJson(response);
        _tables = _branchTableData?.tables ?? [];
        _applySearch();
        log('Tables: Fetched ${_tables.length} tables for branch $branchId');
      } else {
        _branchTableData = null;
        _tables = [];
        _filteredTables = [];
      }
    } catch (e, stackTrace) {
      log('Tables: Error fetching tables: $e');
      log('StackTrace: $stackTrace');
      _branchTableData = null;
      _tables = [];
      _filteredTables = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Search tables
  void searchTables(String query) {
    _searchQuery = query.trim().toLowerCase();
    _applySearch();
    notifyListeners();
  }

  /// Silent reset for use in dispose() — does NOT call notifyListeners()
  void resetSearchOnDispose() {
    _searchQuery = '';
    _filteredTables = List.from(_tables);
  }

  void _applySearch() {
    if (_searchQuery.isEmpty) {
      _filteredTables = List.from(_tables);
    } else {
      _filteredTables = _tables.where((table) {
        final tableNo = (table.tableNo ?? '').toLowerCase();
        final tableName = (table.tableName ?? '').toLowerCase();
        final tableType = (table.tableType ?? '').toLowerCase();
        return tableNo.contains(_searchQuery) ||
            tableName.contains(_searchQuery) ||
            tableType.contains(_searchQuery);
      }).toList();
    }
  }

  // Update table
  Future<bool> updateTable({
    required BuildContext context,
    required int tableId,
    required Map<String, dynamic> data,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().patch(
        '${ApiEndpoint.updateBranchTable}$tableId',
        body: data,
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        NotifySnackBar.show("Table updated successfully", SnackBarType.Success);
        return true;
      }
      return false;
    } catch (e) {
      LoaderOverlay.hide();
      log('Tables: Error updating table: $e');
      NotifySnackBar.show("Failed to update table", SnackBarType.Fail);
      return false;
    }
  }
}
