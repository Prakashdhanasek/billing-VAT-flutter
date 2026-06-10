import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_ledger_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/model/GetAllAccountGroup_model.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/model/GetAllBaseGroup_model.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/model/get_ledger_detail_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class LedgerController extends ChangeNotifier {
  bool _isLoading = true;
  List<GetLedgerResponseModel> _allLedgers = [];
  List<GetLedgerResponseModel> _filteredLedgers = [];
  String _searchQuery = '';
  GetLedgerDetailModel? _ledgerDetail;

  // Getters
  bool get isLoading => _isLoading;
  List<GetLedgerResponseModel> get allLedgers => _allLedgers;
  List<GetLedgerResponseModel> get filteredLedgers => _filteredLedgers;
  String get searchQuery => _searchQuery;
  GetLedgerDetailModel? get ledgerDetail => _ledgerDetail;

  int get totalLedgers => _allLedgers.length;

  void resetData() {
    _isLoading = false;
    _allLedgers = [];
    _filteredLedgers = [];
    _searchQuery = '';
    _ledgerDetail = null;
    _selectedBranchFilter = null;
    notifyListeners();
  }

  // Clear ledger detail data
  void clearLedgerDetail() {
    _ledgerDetail = null;
    notifyListeners();
  }

  //Get all Ledgers from API
  Future<void> getLedgers({required BuildContext context}) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);

      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);

        // Get the user's current branch for default filtering
        final currentBranchId = await SecureStorage.getBranchId();

        // Fetch ledgers and related data for name lookups
        final rows = await db.select(db.ledgers).get();
        final store = await dao.getFirstStore();
        final branches = await dao.getAllBranches();
        final accountGroups = await db.select(db.accountGroups).get();

        // Build lookup maps
        final branchMap = {for (final b in branches) b.id: b.branchName};
        final groupMap = {for (final g in accountGroups) g.id: g.groupName};
        final storeName = store?.storeName;

        _allLedgers = rows.map((r) => GetLedgerResponseModel(
          id: r.id,
          ledgerCode: r.ledgerCode,
          title: r.title,
          accountGroupId: r.accountGroupId,
          accountGroupName: groupMap[r.accountGroupId],
          storeId: r.storeId,
          storeName: storeName,
          branchId: r.branchId,
          branchName: r.branchId != null ? branchMap[r.branchId] : null,
        )).toList();
        _filteredLedgers = List.from(_allLedgers);

        // Auto-select current user's branch, or first branch if not available
        if (_selectedBranchFilter == null) {
          if (currentBranchId != null && currentBranchId.isNotEmpty) {
            _selectedBranchFilter = currentBranchId;
          } else if (branches.isNotEmpty) {
            _selectedBranchFilter = branches.first.id.toString();
          }
        }

        _applyFilters();
        _setLoading(false);
      } else {
        ApiProvider apiProvider = ApiProvider();
        final response = await apiProvider.get(
          ApiEndpoint.getLedger,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _allLedgers = response
              .map((item) => GetLedgerResponseModel.fromJson(item))
              .toList();
          _filteredLedgers = List.from(_allLedgers);
          _applyFilters();
          _setLoading(false);
        } else {
          _allLedgers = [];
          _filteredLedgers = [];
          _setLoading(false);
          NotifySnackBar.show("No ledgers found", SnackBarType.Fail);
        }
      }
    } catch (e) {
      _setLoading(false);
      _allLedgers = [];
      _filteredLedgers = [];
      NotifySnackBar.show(
        "Error loading ledgers: ${e.toString()}",
        SnackBarType.Fail,
      );
      notifyListeners();
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Filter variables
  String? _selectedBranchFilter;

  // Getters for filter
  String? get selectedBranchFilter => _selectedBranchFilter;
  bool get hasActiveFilters => _selectedBranchFilter != null;

  // Apply branch filter
  void applyBranchFilter({String? branchId}) {
    _selectedBranchFilter = branchId;
    _applyFilters();
    notifyListeners();
  }

  // Clear filters — reset to current branch (never show all branches)
  Future<void> clearFilters() async {
    _searchQuery = '';
    // Reset to user's current branch so we always filter by branch
    final currentBranchId = await SecureStorage.getBranchId();
    if (currentBranchId != null && currentBranchId.isNotEmpty) {
      _selectedBranchFilter = currentBranchId;
    }
    _applyFilters();
    notifyListeners();
  }

  // Apply all filters
  void _applyFilters() {
    _filteredLedgers = _allLedgers.where((ledger) {
      // Branch filter
      if (_selectedBranchFilter != null) {
        if (ledger.branchId?.toString() != _selectedBranchFilter) {
          return false;
        }
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        if (!(ledger.title?.toLowerCase().contains(_searchQuery) ?? false)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // Search ledgers
  void searchLedgers(String query) {
    _searchQuery = query.toLowerCase();
    _applyFilters();
    notifyListeners();
  }

  //Add ledger
  Future<void> addLedger({
    required BuildContext context,
    required AddLedgerRequestModel ledgerData,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _setLoading(true);
        LoaderOverlay.show(context);
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);

        // Generate LEDG0001, LEDG0002, ... series
        final existingLedgers = await dao.getLedgers();
        int maxNum = 0;
        for (final l in existingLedgers) {
          final code = l.ledgerCode;
          if (code != null && code.startsWith('LEDG')) {
            final num = int.tryParse(code.substring(4));
            if (num != null && num > maxNum) maxNum = num;
          }
        }
        final ledgerCode = 'LEDG${(maxNum + 1).toString().padLeft(4, '0')}';

        // Get current branch/store
        final branchIdStr = await SecureStorage.getBranchId();
        final storeIdStr = await SecureStorage.getStoreId();
        final branchId = branchIdStr != null ? int.tryParse(branchIdStr) : null;
        final storeId = storeIdStr != null ? int.tryParse(storeIdStr) : null;

        // Resolve accountGroupId from group name
        int accountGroupId = 0;
        if (ledgerData.group != null) {
          final groups = await db.select(db.accountGroups).get();
          final match = groups.where((g) => g.groupName == ledgerData.group).toList();
          if (match.isNotEmpty) accountGroupId = match.first.id;
        }

        await db.into(db.ledgers).insert(LedgersCompanion(
          ledgerCode: Value(ledgerCode),
          title: Value(ledgerData.title ?? ''),
          accountGroupId: Value(accountGroupId),
          branchId: Value(branchId),
          storeId: Value(storeId),
        ));

        NotifySnackBar.show('Ledger added successfully', SnackBarType.Success);
        await getLedgers(context: context);
      } catch (e) {
        NotifySnackBar.show('Error adding ledger: $e', SnackBarType.Fail);
      } finally {
        _setLoading(false);
        LoaderOverlay.hide();
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.addLedger,
        body: ledgerData.toJson(),
        requiresAuth: true,
      );

      if (response != null && !(response is Map && response.containsKey('message'))) {
        NotifySnackBar.show("Ledger added successfully", SnackBarType.Success);
        await getLedgers(context: context);
      } else if (response != null && response is Map && response.containsKey('message')) {
        NotifySnackBar.show(response['message'], SnackBarType.Fail);
      } else {
        NotifySnackBar.show("Failed to add ledger", SnackBarType.Fail);
      }
    } catch (e) {
      String errorMessage = "Error adding ledger";
      if (e is DioError) {
        if (e.response != null && e.response!.data != null && e.response!.data['message'] != null) {
          errorMessage = e.response!.data['message'];
        } else {
          errorMessage = e.message ?? "Unknown error";
        }
      } else {
        errorMessage = e.toString();
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _setLoading(false);
      LoaderOverlay.hide();
    }
  }

  // Update ledger
  Future<void> updateLedger({
    required BuildContext context,
    required String ledgerId,
    required AddLedgerRequestModel ledgerData,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.getLedger}/$ledgerId',
        body: ledgerData.toJson(),
        requiresAuth: true,
      );

      if (response != null && !(response is Map && response.containsKey('message'))) {
        NotifySnackBar.show(
          "Ledger updated successfully",
          SnackBarType.Success,
        );
        await getLedgers(context: context);
      } else if (response != null && response is Map && response.containsKey('message')) {
        NotifySnackBar.show(response['message'], SnackBarType.Fail);
      } else {
        NotifySnackBar.show("Failed to update ledger", SnackBarType.Fail);
      }
    } catch (e) {
      String errorMessage = "Error updating ledger";
      if (e is DioError) {
        if (e.response != null && e.response!.data != null && e.response!.data['message'] != null) {
          errorMessage = e.response!.data['message'];
        } else {
          errorMessage = e.message ?? "Unknown error";
        }
      } else {
        errorMessage = e.toString();
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _setLoading(false);
      LoaderOverlay.hide();
    }
  }

  Future<void> deleteLedger({
    required BuildContext context,
    required String ledgerId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        '${ApiEndpoint.deleteLedger}$ledgerId',
        requiresAuth: true,
      );

      if (response != null && !(response is Map && response.containsKey('message'))) {
        NotifySnackBar.show(
          "Ledger deleted successfully",
          SnackBarType.Success,
        );
        await getLedgers(context: context);
      } else if (response != null && response is Map && response.containsKey('message')) {
        NotifySnackBar.show(response['message'], SnackBarType.Fail);
      } else {
        NotifySnackBar.show("Failed to delete ledger", SnackBarType.Fail);
      }
    } catch (e) {
      String errorMessage = "Error deleting ledger";
      if (e is DioError) {
        if (e.response != null && e.response!.data != null && e.response!.data['message'] != null) {
          errorMessage = e.response!.data['message'];
        } else {
          errorMessage = e.message ?? "Unknown error";
        }
      } else {
        errorMessage = e.toString();
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _setLoading(false);
      LoaderOverlay.hide();
    }
  }

  // Clear search
  void clearSearch() {
    _searchQuery = '';
    _filteredLedgers = List.from(_allLedgers);
    notifyListeners();
  }

  // Refresh ledgers
  Future<void> refreshLedgers({required BuildContext context}) async {
    await getLedgers(context: context);
  }

  // Fetch ledger detail by ID
  Future<void> fetchLedgerDetail({
    required BuildContext context,
    required int ledgerId,
    DateTime? fromDate,
    DateTime? toDate,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _setLoading(true);
        LoaderOverlay.show(context);

        final db = AppDatabase.instance;

        // Get ledger from local DB
        final ledgerRows = await (db.select(db.ledgers)
          ..where((l) => l.id.equals(ledgerId)))
          .get();

        if (ledgerRows.isEmpty) {
          _ledgerDetail = null;
          _setLoading(false);
          NotifySnackBar.show('Ledger not found', SnackBarType.Fail);
          return;
        }

        final ledger = ledgerRows.first;

        // Get account group name
        final groupRows = await (db.select(db.accountGroups)
          ..where((g) => g.id.equals(ledger.accountGroupId)))
          .get();
        final accountGroupName = groupRows.isNotEmpty ? groupRows.first.groupName : null;

        // Build transactions from JournalEntryDetails joined with JournalEntries
        List<LedgerTransaction> transactions = [];
        final detailRows = await (db.select(db.journalEntryDetails)
          ..where((d) => d.ledgerId.equals(ledgerId)))
          .get();

        if (detailRows.isNotEmpty) {
          double runningBalance = 0;
          int txNo = 1;

          // Collect all journal entry IDs to fetch in one query
          final journalIds = detailRows.map((d) => d.journalEntryId).toSet();
          final journalRows = await (db.select(db.journalEntries)
            ..where((j) => j.id.isIn(journalIds)))
            .get();
          final journalMap = {for (final j in journalRows) j.id: j};

          for (final detail in detailRows) {
            final journal = journalMap[detail.journalEntryId];

            // Apply date filter if provided
            if (journal != null && fromDate != null) {
              if (journal.voucherDate.isBefore(fromDate)) continue;
            }
            if (journal != null && toDate != null) {
              if (journal.voucherDate.isAfter(toDate.add(const Duration(days: 1)))) continue;
            }

            // Apply saleType filter if provided
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              final refType = (journal?.referenceType ?? '').toLowerCase().replaceAll(' ', '');
              if (refType != saleType.toLowerCase()) continue;
            }

            runningBalance += detail.debitAmount - detail.creditAmount;
            transactions.add(LedgerTransaction(
              no: txNo++,
              invoiceDate: journal?.voucherDate,
              particular: journal?.description ?? detail.narration ?? '',
              invoiceType: journal?.referenceType,
              invoiceNumber: journal?.voucherNo,
              debitAmount: detail.debitAmount,
              creditAmount: detail.creditAmount,
              balanceAmount: runningBalance,
            ));
          }
        }

        final closingBalance = transactions.isNotEmpty
            ? transactions.last.balanceAmount ?? 0.0
            : 0.0;

        _ledgerDetail = GetLedgerDetailModel(
          ledgerId: ledger.id,
          ledgerTitle: ledger.title,
          accountGroupName: accountGroupName,
          openingBalance: 0,
          closingBalance: closingBalance,
          transactions: transactions,
        );

        _setLoading(false);
      } catch (e) {
        _setLoading(false);
        _ledgerDetail = null;
        NotifySnackBar.show(
          'Error loading ledger details: ${e.toString()}',
          SnackBarType.Fail,
        );
      } finally {
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    try {
      _setLoading(true);
      _ledgerDetail = null;
      LoaderOverlay.show(context);

      // Build query parameters
      Map<String, String> queryParams = {};
      if (fromDate != null) {
        queryParams['fromDate'] = fromDate.toIso8601String().split('T')[0];
      }
      if (toDate != null) {
        queryParams['toDate'] = toDate.toIso8601String().split('T')[0];
      }
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams['saleType'] = saleType;
      }

      String url = '${ApiEndpoint.getLedgerDetail}$ledgerId/transactions';
      if (queryParams.isNotEmpty) {
        url +=
            '?${queryParams.entries.map((e) => '${e.key}=${e.value}').join('&')}';
      }

      ApiProvider apiProvider = ApiProvider();
      final response = await apiProvider.get(url, requiresAuth: true);

      if (response != null) {
        _ledgerDetail = GetLedgerDetailModel.fromJson(response);
        _setLoading(false);
      } else {
        _ledgerDetail = null;
        _setLoading(false);
        NotifySnackBar.show("Failed to load ledger details", SnackBarType.Fail);
      }
    } catch (e) {
      _setLoading(false);
      _ledgerDetail = null;
      NotifySnackBar.show(
        "Error loading ledger details: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // API FETCH AccountGroup

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<GetAllAccountGroup> _getAccountGroup = [];
  List<GetAllAccountGroup> get getAccountGroup => _getAccountGroup;

  Future<void> fetchAllAccountGroup({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getAccountGroup = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.accountGroups).get();
        _getAccountGroup = rows.map((r) => GetAllAccountGroup(
          id: r.id,
          groupCode: r.groupCode,
          groupName: r.groupName,
          baseGroupId: r.baseGroupId,
          category: r.category.index,
          createdDate: r.createdDate,
        )).toList();
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/AccountGroup",
          requiresAuth: true,
        );

        final jsonString = jsonEncode(response);
        _getAccountGroup = getAllAccountGroupFromJson(jsonString);
      }

      log("_getAccountGroup count ---> ${_getAccountGroup.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAccountGroup error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // add ledger post

  Future<bool> createLedger({
    required BuildContext context,
    required String title,
    required int accountGroupId,
    required int branchId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);

        // Generate LEDG0001, LEDG0002, ... series
        final existingLedgers = await dao.getLedgers();
        int maxNum = 0;
        for (final l in existingLedgers) {
          final code = l.ledgerCode;
          if (code != null && code.startsWith('LEDG')) {
            final num = int.tryParse(code.substring(4));
            if (num != null && num > maxNum) maxNum = num;
          }
        }
        final ledgerCode = 'LEDG${(maxNum + 1).toString().padLeft(4, '0')}';

        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = storeIdStr != null ? int.tryParse(storeIdStr) : null;

        await db.into(db.ledgers).insert(LedgersCompanion(
          ledgerCode: Value(ledgerCode),
          title: Value(title),
          accountGroupId: Value(accountGroupId),
          branchId: Value(branchId),
          storeId: Value(storeId),
        ));

        NotifySnackBar.show('Ledger added successfully', SnackBarType.Success);
        // ignore: use_build_context_synchronously
        await getLedgers(context: context);
        return true;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.addLedger,
        body: {
          "title": title,
          "accountGroupId": accountGroupId,
          "branchId": branchId,
        },
        requiresAuth: true,
      );

      log("Ledger created response ---> ${jsonEncode(response)}");

      if (response != null && response is Map<String, dynamic>) {
        if (response.containsKey('success')) {
          if (response['success'] == true) {
            // Success response
            final message = response['message'] ?? 'Ledger added successfully';
            NotifySnackBar.show(message, SnackBarType.Success);
            // ignore: use_build_context_synchronously
            await getLedgers(context: context);
            return true;
          } else {
            // Error response
            final message = response['message'] ?? 'Failed to add ledger';
            NotifySnackBar.show(message, SnackBarType.Fail);
            return false;
          }
        } else if (response.containsKey('message')) {
          // Assume error if no success key but has message
          NotifySnackBar.show(response['message'], SnackBarType.Fail);
          return false;
        } else {
          // Success response without success key
          NotifySnackBar.show("Ledger added successfully", SnackBarType.Success);
          // ignore: use_build_context_synchronously
          await getLedgers(context: context);
          return true;
        }
      } else if (response != null) {
        // Success response (not a map)
        NotifySnackBar.show("Ledger added successfully", SnackBarType.Success);
        // ignore: use_build_context_synchronously
        await getLedgers(context: context);
        return true;
      } else {
        NotifySnackBar.show("Failed to add ledger", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Ledger add error ---> $_errorMessage");
      NotifySnackBar.show(
        "Error adding ledger: $_errorMessage",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  List<GetAllBaseGroup> _getBaseGroup = [];
  List<GetAllBaseGroup> get getBaseGroup => _getBaseGroup;

  Future<void> fetchAllBaseGroup({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    _getBaseGroup = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/AccountGroup/base-groups",
        requiresAuth: true,
      );

      log("_getBaseGroup raw response ---> ${jsonEncode(response)}");
      final jsonString = jsonEncode(response);
      _getBaseGroup = getAllBaseGroupFromJson(jsonString);

      log("_getBaseGroup count ---> ${_getBaseGroup.length}");
      for (var group in _getBaseGroup) {
        log("BaseGroup: id=${group.id}, name=${group.name}");
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("_getBaseGroup error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Create Account Group
  Future<bool> createAccountGroup({
    required BuildContext context,
    required String groupName,
    required int baseGroupId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/AccountGroup",
        body: {"groupName": groupName, "baseGroupId": baseGroupId},
        requiresAuth: true,
      );

      log("Account Group created response ---> ${jsonEncode(response)}");

      if (response != null) {
        NotifySnackBar.show(
          "Account Group added successfully",
          SnackBarType.Success,
        );
        // Refresh account groups list
        // ignore: use_build_context_synchronously
        await fetchAllAccountGroup(context: context);
        return true;
      } else {
        NotifySnackBar.show("Failed to add account group", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Account Group add error ---> $_errorMessage");
      NotifySnackBar.show(
        "Error adding account group: $_errorMessage",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
