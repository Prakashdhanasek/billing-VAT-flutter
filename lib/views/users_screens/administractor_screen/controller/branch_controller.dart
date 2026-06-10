import 'dart:developer';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:flutter/material.dart';

class BranchController extends ChangeNotifier {
  final ApiProvider apiProvider = ApiProvider();

  List<GetBranchResponseModel> _branches = [];
  List<GetBranchResponseModel> get branches => _branches;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Reset all branch data (call on logout)
  void resetData() {
    _branches = [];
    _isLoading = false;
    notifyListeners();
  }

  /// Get all branches
  Future<void> getBranches({required BuildContext context}) async {
    if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
      await _loadBranchesFromLocalDb();
      return;
    }
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.get(
        ApiEndpoint.getBranch,
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        // Handle wrapped response with 'branch' or 'branches' array
        if (response is Map && (response['branch'] is List || response['branches'] is List)) {
          final dynamic list = (response['branch'] is List)
              ? response['branch']
              : response['branches'];

          _branches = (list as List)
              .whereType<Map>()
              .map((branch) => GetBranchResponseModel.fromJson(
                    Map<String, dynamic>.from(branch),
                  ))
              .toList();
          log("Fetched ${_branches.length} branches successfully");
          notifyListeners();
        } else if (response is List) {
          // Fallback for direct array response
          _branches = response
              .whereType<Map>()
              .map((branch) => GetBranchResponseModel.fromJson(
                    Map<String, dynamic>.from(branch),
                  ))
              .toList();
          log("Fetched ${_branches.length} branches successfully");
          notifyListeners();
        } else {
          log("Unexpected response format, falling back to local DB");
          await _loadBranchesFromLocalDb();
        }
      } else {
        log("API returned null, falling back to local DB");
        await _loadBranchesFromLocalDb();
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error fetching branches: $e');
      log('Stacktrace: $stacktrace');
      await _loadBranchesFromLocalDb();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load branches from local Drift DB for offline mode
  Future<void> _loadBranchesFromLocalDb() async {
    try {
      _isLoading = true;
      notifyListeners();

      final db = AppDatabase.instance;
      final localBranches = await db.select(db.branches).get();

      _branches = localBranches.map((b) => GetBranchResponseModel(
        id: b.id,
        storeId: b.storeId,
        adminId: b.adminId,
        branchName: b.branchName,
        branchCode: b.branchCode,
        branchType: b.branchType,
        status: b.status,
        address: b.address,
        city: b.city,
        state: b.state,
        pincode: b.pincode,
        regionalLanguage: b.regionalLanguage,
        invoicePrefix: b.invoicePrefix,
        invoiceLastNumber: b.invoiceLastNumber,
        localSalesInvoicePrefix: b.localSalesInvoicePrefix,
        localSalesInvoiceLastNumber: b.localSalesInvoiceLastNumber,
        tableCount: b.tableCount,
      )).toList();

      log('Loaded ${_branches.length} branches from local DB');
    } catch (e) {
      log('Error loading branches from local DB: $e');
      _branches = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
